-- | Runs every test.
module Test.Main (main) where

import Prelude

import Data.Maybe (Maybe(..))
import Data.Time.Duration (Milliseconds(..))
import Effect (Effect)
import Test.Contract as Contract
import Test.Flow.Entries as Entries
import Test.Flow.Files as Files
import Test.Flow.Frame as Frame
import Test.Flow.Journal as Journal
import Test.Flow.Money as Money
import Test.Flow.Offline as Offline
import Test.Flow.Planning as Planning
import Test.Style as Style
import Test.Value as Value
import Test.Spec.Reporter.Console (consoleReporter)
import Test.Spec.Runner.Node (runSpecAndExitProcess')
import Test.Spec.Runner.Node.Config as Config

main :: Effect Unit
main = runSpecAndExitProcess'
  { defaultConfig: Config.defaultConfig { timeout = Just (Milliseconds 15000.0) }, parseCLIOptions: true }
  [ consoleReporter ]
  do
    Value.spec
    Contract.spec
    Style.spec
    Frame.spec
    Entries.spec
    Money.spec
    Files.spec
    Planning.spec
    Journal.spec
    Offline.spec
