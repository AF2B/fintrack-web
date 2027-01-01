-- | Money, dates and shares: what is read, written and calculated.
module Test.Value (spec) where

import Prelude

import Data.Array as Array
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Data.String as String
import FinTrack.Ui.LineChart as LineChart
import FinTrack.Value.Calendar (Month)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Quantity as Quantity
import FinTrack.Value.Share as Share
import Test.QuickCheck (class Arbitrary, (===))
import Test.QuickCheck.Gen (Gen, chooseInt, elements, vectorOf)
import Data.Array.NonEmpty as NonEmpty
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.Spec.QuickCheck (quickCheck)

-- | The digits of an amount: whole numbers that no `Int` holds are in it too.
newtype Digits = Digits String

instance Arbitrary Digits where
  arbitrary = do
    size <- chooseInt 1 13
    first <- digit [ "1", "2", "3", "4", "5", "6", "7", "8", "9" ]
    others <- vectorOf (size - 1) (digit [ "0", "1", "2", "3", "4", "5", "6", "7", "8", "9" ])
    pure (Digits (first <> String.joinWith "" others))

digit :: Array String -> Gen String
digit = elements <<< NonEmpty.appendArray (NonEmpty.singleton "1")

newtype AMonth = AMonth String

instance Arbitrary AMonth where
  arbitrary = do
    year <- chooseInt 1000 9999
    month <- chooseInt 1 12
    pure (AMonth (show year <> "-" <> (if month < 10 then "0" else "") <> show month))

spec :: Spec Unit
spec = do
  describe "money" money
  describe "calendar" calendar
  describe "shares" shares
  describe "chart" chart
  describe "quantities" quantities

money :: Spec Unit
money = do
  it "is written as it is read, with any number of digits" $ quickCheck \(Digits digits) ->
    let
      amount = Cents.readSigned (whole digits <> "," <> cents digits)
    in
      map Cents.digits amount === Just digits

  it "reads back what it writes, on both sides of zero" $ quickCheck \(Digits digits) owes ->
    let
      amount = signed owes <$> Cents.read (whole digits <> "," <> cents digits)
    in
      (Cents.readSigned <<< Cents.write =<< amount) === amount

  it "accepts what a person usually types" $
    for_
      [ { typed: "1.234,56", digits: "123456" }
      , { typed: "1234,5", digits: "123450" }
      , { typed: "R$ 10", digits: "1000" }
      , { typed: "10.000", digits: "1000000" }
      , { typed: "0,07", digits: "7" }
      ]
      \{ typed, digits } -> map Cents.digits (Cents.read typed) `shouldEqual` Just digits

  it "refuses what is not an amount" $
    for_ [ "", "abc", "1,234", "1.23,4", "--1", "1e3", "0x10", "12.34.5", "1,2,3", " " ] \typed ->
      map Cents.digits (Cents.read typed) `shouldEqual` Nothing

  it "is shown with its sign" do
    map Cents.format (Cents.readSigned "-1.234,5") `shouldEqual` Just "-R$\x0000A01.234,50"
    map Cents.format (Cents.readSigned "") `shouldEqual` Just "R$\x0000A00,00"
  where
  signed :: Boolean -> Cents -> Cents
  signed owes = if owes then Cents.negated else identity
  padded digits = String.joinWith "" (Array.replicate (3 - String.length digits) "0") <> digits
  split digits = String.splitAt (String.length (padded digits) - 2) (padded digits)
  whole = _.before <<< split
  cents = _.after <<< split

calendar :: Spec Unit
calendar = do
  it "goes back and forth in the months" $ quickCheck \(AMonth text) -> do
    let there = map (Calendar.addMonths 25) (month text)
    map (Calendar.monthText <<< Calendar.addMonths (-25)) there === Just text

  it "goes from December to January" $
    map (Calendar.monthText <<< Calendar.addMonths 1) (month "2026-12") `shouldEqual` Just "2027-01"

  it "goes back and forth in the days" do
    map (Calendar.dayText <<< Calendar.addDays (-1)) (Calendar.readDay "2028-03-01") `shouldEqual` Just "2028-02-29"
    map (Calendar.dayText <<< Calendar.addDays 1) (Calendar.readDay "2026-12-31") `shouldEqual` Just "2027-01-01"

  it "knows which days exist" do
    map Calendar.dayText (Calendar.readDay "2028-02-29") `shouldEqual` Just "2028-02-29"
    for_ [ "2027-02-29", "2026-04-31", "2026-00-10", "26-04-10", "2026-4-1", "" ] \text ->
      map Calendar.dayText (Calendar.readDay text) `shouldEqual` Nothing

  it "writes days and months for a person" do
    map Calendar.formatDay (Calendar.readDay "2026-04-06") `shouldEqual` Just "06/04/2026"
    map Calendar.formatMonth (month "2026-03") `shouldEqual` Just "março de 2026"
  where
  month :: String -> Maybe Month
  month = Calendar.readMonth

shares :: Spec Unit
shares = it "never divides by zero" do
  Share.toPercent (Share.ofLargest Cents.zero Cents.zero) `shouldEqual` 0.0

quantities :: Spec Unit
quantities = do
  it "are written as they are read" $
    for_ [ { typed: "2", written: "2" }, { typed: "0,435", written: "0,435" }, { typed: "1.5", written: "1,5" } ]
      \{ typed, written } -> map Quantity.format (Quantity.read typed) `shouldEqual` Just written

  it "are above zero, and never more than the services accept" $
    for_ [ "", "0", "0,0", "-1", "1e3", "0,00001", "100001", "1,2,3", "abc" ] \typed ->
      map Quantity.format (Quantity.read typed) `shouldEqual` Nothing

chart :: Spec Unit
chart = it "finds the closest point" do
  LineChart.nearest 65.0 [ 0.0, 40.0, 100.0 ] `shouldEqual` Just 1
  LineChart.nearest 90.0 [ 0.0, 40.0, 100.0 ] `shouldEqual` Just 2
