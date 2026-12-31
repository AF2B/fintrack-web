-- | A button that saves a file, and says when it could not.
module FinTrack.Ui.Download
  ( Download
  , Slot
  , button
  ) where

import Prelude

import FinTrack.Env (AppM)
import FinTrack.Env as Env
import FinTrack.Server.Http as Http
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Html (css, maybeHtml)
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Progress (Progress(..))
import FinTrack.Ui.Progress as Progress
import FinTrack.Words.Files as Words
import Data.Maybe (Maybe(..))
import Halogen as H
import Halogen.HTML as HH
import Type.Proxy (Proxy(..))

type Download =
  { label :: String
  , path :: String -- ^ address of the file in the services
  , name :: String -- ^ name that the browser suggests
  }

type Slot = forall query. H.Slot query Void String

type State = { download :: Download, progress :: Progress }

data Action
  = Receive Download
  | Save

button :: forall action slots. Download -> H.ComponentHTML action (download :: Slot | slots) AppM
button download = HH.slot_ (Proxy @"download") download.label component download

component :: forall query. H.Component query Download Void AppM
component = H.mkComponent
  { initialState: \download -> { download, progress: Idle }
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, receive = Just <<< Receive }
  }

handle :: Action -> H.HalogenM State Action () Void AppM Unit
handle = case _ of
  Receive download -> H.modify_ _ { download = download }
  Save -> do
    { download: { path, name } } <- H.get
    Progress.track (Env.attempt (Http.save path name)) pure

render :: forall widget. State -> HH.HTML widget Action
render { download, progress } = HH.div [ css "joined" ]
  [ Button.view ((Button.secondary label Save) { isDisabled = isRunning })
  , maybeHtml (Progress.failureOf progress) Page.failure
  ]
  where
  isRunning = Progress.isRunning progress
  label = if isRunning then Words.preparing else download.label
