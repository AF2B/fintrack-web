-- | The frame of the site: the header, and the page of the address.
module FinTrack.App
  ( component
  ) where

import Prelude

import Control.Monad.Reader (ask, asks)
import Data.Foldable (for_)
import Data.Maybe (Maybe(..), maybe)
import Effect.Class (liftEffect)
import FinTrack.Delivery as Delivery
import FinTrack.Env (AppM)
import FinTrack.Memory as Memory
import FinTrack.Navigation as Navigation
import FinTrack.Page.Accounts as Accounts
import FinTrack.Page.Charts as Charts
import FinTrack.Page.Commitments as Commitments
import FinTrack.Page.Goals as Goals
import FinTrack.Page.History as History
import FinTrack.Page.Home as Home
import FinTrack.Page.Journal as Journal
import FinTrack.Page.Prices as Prices
import FinTrack.Page.Settings as Settings
import FinTrack.Page.Simulation as Simulation
import FinTrack.Route (Page(..))
import FinTrack.Route as Route
import FinTrack.Server.Failure (Failure)
import FinTrack.Server.Query as Query
import FinTrack.Server.Remote (Remote(..))
import FinTrack.Server.Remote as Remote
import FinTrack.Server.Session (Session)
import FinTrack.Server.Shared as Shared
import FinTrack.Env as Env
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Html (css, maybeHtml, whenHtml)
import FinTrack.Ui.Page as Page
import FinTrack.Words.Fallback as Fallback
import FinTrack.Words.Layout as Words
import FinTrack.Words.Offline as Offline
import FinTrack.Words.Remote as RemoteWords
import Halogen as H
import Halogen.HTML as HH
import Halogen.HTML.Events as HE
import Halogen.HTML.Properties as HP
import Halogen.HTML.Properties.ARIA as ARIA
import Type.Proxy (Proxy(..))
import Web.UIEvent.MouseEvent (MouseEvent)

type State =
  { address :: String
  , session :: Remote Session
  , stale :: Maybe Failure -- ^ why what is on the screen may be old
  , isOffline :: Boolean
  }

data Action
  = Follow
  | ShowAddress String
  | ShowSession (Remote Session)
  | ShowStale (Maybe Failure)
  | ShowOffline Boolean
  | Refresh -- ^ the person came back
  | Go Page MouseEvent
  | Retry
  | Reconnect
  | SignOut

-- | The page on the screen, told from the others by its path.
type Slots = (page :: forall query. H.Slot query Void String)

component :: forall query input output. H.Component query input output AppM
component = H.mkComponent
  { initialState: \_ -> { address: "", session: Loading, stale: Nothing, isOffline: false }
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Follow }
  }

handle :: forall output. Action -> H.HalogenM State Action Slots output AppM Unit
handle = case _ of
  Follow -> do
    { queries, registry, isOffline } <- H.lift ask
    void (H.subscribe (ShowAddress <$> Navigation.moves))
    void (H.subscribe (Refresh <$ Navigation.returns))
    void (H.subscribe (ShowSession <$> Query.watch queries.session unit))
    void (H.subscribe (ShowStale <$> Query.staleness registry))
    void (H.subscribe (ShowOffline <$> Shared.watch isOffline))
    void (H.fork (H.lift Delivery.keepDelivering))
    handle <<< ShowAddress =<< liftEffect Navigation.whereNow
  ShowAddress address -> do
    H.modify_ _ { address = address }
    liftEffect (Navigation.setTitle (titleOf (Route.fromPath address)))
  ShowSession session -> do
    H.modify_ _ { session = session }
    for_ (Remote.loaded session) \{ email } -> H.lift (Delivery.welcome email)
  ShowStale stale -> H.modify_ _ { stale = stale }
  ShowOffline isOffline -> H.modify_ _ { isOffline = isOffline }
  Refresh -> do
    registry <- H.lift (asks _.registry)
    liftEffect (Query.refreshOld registry)
    H.lift Delivery.deliver
  Go page event -> liftEffect (Navigation.follow page event)
  Retry -> H.lift Env.retry
  Reconnect -> H.lift Delivery.deliver
  SignOut -> liftEffect Memory.forget

product :: String
product = "FinTrack"

titleOf :: Maybe Page -> String
titleOf page = maybe Fallback.notFoundTitle Route.name page <> " · " <> product

render :: State -> H.ComponentHTML Action Slots AppM
render { address, session, stale, isOffline } = HH.div [ css "joined" ]
  [ header { goTo: Go, signOut: SignOut } page (Remote.loaded session)
  , HH.main [ css "main" ]
      [ if isOffline then offlineNotice else maybeHtml stale (Page.failureWithRetry Retry)
      , maybe notFound pageOf page
      ]
  ]
  where
  page = Route.fromPath address

-- | Everything that failed has the same cause, which is not an error.
offlineNotice :: forall widget. HH.HTML widget Action
offlineNotice = HH.div [ css "notice", ARIA.role "status" ]
  [ HH.p_ [ HH.text Offline.notice ]
  , Button.view (Button.secondary RemoteWords.retry Reconnect)
  ]

pageOf :: Page -> H.ComponentHTML Action Slots AppM
pageOf page = HH.slot_ (Proxy @"page") (Route.path page) (componentOf page) unit

componentOf :: forall query. Page -> H.Component query Unit Void AppM
componentOf = case _ of
  Home -> Home.component
  Commitments -> Commitments.component
  Simulation -> Simulation.component
  Accounts -> Accounts.component
  Charts -> Charts.component
  Prices -> Prices.component
  Goals -> Goals.component
  History -> History.component
  Journal -> Journal.component
  Settings -> Settings.component

-- | The logo, the menu and who is here.
header
  :: forall widget action
   . { goTo :: Page -> MouseEvent -> action, signOut :: action }
  -> Maybe Page
  -> Maybe Session
  -> HH.HTML widget action
header { goTo, signOut } current session = HH.header [ css "header" ]
  [ Navigation.link goTo Home [ css "brand" ]
      [ HH.text Words.brand, HH.span [ css "brand-mark" ] [ HH.text Words.brandMark ] ]
  , HH.nav [ css "menu", ARIA.label Words.navigation ] (map item Route.pages)
  , maybeHtml session (person signOut)
  ]
  where
  item page = Navigation.link goTo page
    ( [ css "menu-item" ]
        <> if Just page == current then [ HP.attr (HH.AttrName "aria-current") "page" ] else []
    )
    [ HH.text (Route.name page) ]

-- | Whoever uses the site alone, without a login, has no e-mail.
person :: forall widget action. action -> Session -> HH.HTML widget action
person signOut { email, shared } = whenHtml (email /= "") \_ -> HH.div [ css "person" ]
  [ HH.span_ [ HH.text email ]
  , whenHtml shared \_ -> HH.span_ [ HH.text Words.family ]
  , HH.a [ HP.href signOutAddress, HE.onClick (const signOut) ] [ HH.text Words.signOut ]
  ]

signOutAddress :: String
signOutAddress = "/oauth2/sign_out"

notFound :: H.ComponentHTML Action Slots AppM
notFound = HH.div [ css "joined" ]
  [ HH.h1_ [ HH.text Fallback.notFoundTitle ]
  , HH.p_ [ HH.text Fallback.notFoundDescription ]
  , Navigation.link Go Home [] [ HH.text Fallback.backHome ]
  ]
