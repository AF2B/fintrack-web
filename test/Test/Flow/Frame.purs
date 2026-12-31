-- | What is around every page.
module Test.Flow.Frame (spec) where

import Prelude

import Data.Array as Array
import Data.Foldable (for_)
import Effect.Class (liftEffect)
import FinTrack.Route as Route
import FinTrack.Words.Fallback as Fallback
import FinTrack.Words.Layout as Layout
import FinTrack.Words.Settings as Settings
import Test.Json (json)
import Test.Sample as Sample
import Test.Site (attribute, click, gone, has, heading, link, namesOf, navigation, onSite, pageTitle, sees, text, (:=), (\>))
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

spec :: Spec Unit
spec = describe "frame" do
  it "has the logo, which goes to the first page, in every page" $
    for_ Route.pages \page -> onSite (Route.path page) [] \_ ->
      attribute "href" (link "BORBA.") "/"

  it "marks the current page in the menu" $ onSite "/metas" [] \_ -> do
    let menu = navigation Layout.navigation
    sees menu
    items <- namesOf (menu \> link "")
    items `shouldEqual` map Route.name Route.pages
    attribute "aria-current" (menu \> link "Metas") "page"
    attribute "aria-current" (menu \> link "Planilha") ""

  it "names the tab after the page, also when it changes" $ onSite "/" everything \_ -> do
    for_ (Array.reverse Route.pages) \page -> do
      click (navigation Layout.navigation \> link (Route.name page))
      sees (heading (Route.name page))
      title <- liftEffect pageTitle
      title `shouldEqual` (Route.name page <> " · FinTrack")

  it "explains an address that does not exist" $ onSite "/nada" [] \_ -> do
    sees (heading Fallback.notFoundTitle)
    attribute "href" (link Fallback.backHome) "/"
    title <- liftEffect pageTitle
    title `shouldEqual` "Página não encontrada · FinTrack"

  it "shows who is signed in and how to leave" $
    onSite "/" [ "GET /session" := json """{ "email": "ana@example.com" }""" ] \_ -> do
      sees (text "ana@example.com")
      attribute "href" (link Layout.signOut) "/oauth2/sign_out"

  it "tells when a family shares the data, and warns before erasing them" $
    onSite "/ajustes"
      [ "GET /session" := json """{ "email": "ana@example.com", "shared": true }""" ]
      \_ -> do
        sees (text Layout.family)
        sees (text Settings.familyNote)

  it "hides the person where there is no login" $ onSite "/" Sample.home \_ -> do
    has (heading "Planilha") "Planilha"
    gone (link Layout.signOut)
  where
  everything = Sample.accounts <> Sample.home
