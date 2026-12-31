-- | Starts the site.
module Main (main) where

import Prelude

import Effect (Effect)
import FinTrack.App as App
import FinTrack.Env as Env
import Halogen as H
import Halogen.Aff as HA
import Halogen.VDom.Driver (runUI)

main :: Effect Unit
main = do
  env <- Env.new
  HA.runHalogenAff do
    body <- HA.awaitBody
    runUI (H.hoist (Env.run env) App.component) unit body
