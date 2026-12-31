-- | The classes of the pages and the ones of the style sheets are the same.
module Test.Style (spec) where

import Prelude

import Data.Array as Array
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

foreign import styled :: Array String

foreign import asked :: Array String

foreign import mentioned :: Array String

spec :: Spec Unit
spec = describe "style" do
  it "exists for every class that a page uses" $ Array.difference asked styled `shouldEqual` []
  it "is used by some page" $ Array.difference styled mentioned `shouldEqual` []
