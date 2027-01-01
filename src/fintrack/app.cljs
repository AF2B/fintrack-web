(ns fintrack.app
  "Runs the site in a browser: it draws the state, turns what a person does into
   actions, and does what the program asks for."
  (:require
   [fintrack.browser.camera :as camera]
   [fintrack.browser.dialog :as dialog]
   [fintrack.browser.event :as event]
   [fintrack.browser.network :as network]
   [fintrack.browser.storage :as storage]
   [fintrack.frame :as frame]
   [fintrack.program :as program]
   [replicant.dom :as replicant]))

(def ^:private worker-path "/sw.js")

(defonce ^:private state (atom program/start))

(defonce ^:private waiting
  ;; The actions that did not run yet, in order, and whether one is running: an
  ;; action may ask for others while the page is being drawn.
  (atom {:actions  []
         :running? false}))

(defn- two-digits
  [number]
  (.padStart (str number) 2 "0"))

(defn- today
  "The day of the clock of this computer."
  [^js/Date now]
  (str (.getFullYear now)
       "-"
       (two-digits (inc (.getMonth now)))
       "-"
       (two-digits (.getDate now))))

(defn- world
  []
  (let [now (js/Date.)]
    {:now      (.getTime now)
     :today    (today now)
     :fresh-id (js/crypto.randomUUID)
     :kept     storage/kept}))

(defn- go!
  [dispatch! path]
  (js/history.pushState nil "" path)
  (dispatch! [:route/show path])
  (js/window.scrollTo 0 0))

(defn- focus-on!
  [id]
  (some-> (js/document.getElementById id) .focus))

(defn- start-camera!
  [dispatch! {:keys [id seen failed]}]
  (camera/start! id
                 #(dispatch! (conj seen %))
                 #(dispatch! failed)))

(defn- save!
  [dispatch! {:keys [place json done]}]
  (let [accepted? (storage/save! place json)]
    (when done
      (dispatch! (conj done accepted?)))))

(defn- perform!
  "Does what the program asked for. What comes of it is another action."
  [dispatch! [kind argument]]
  ;; No default: an unknown effect is a defect and must fail.
  (case kind
    :http/send      (network/send! argument
                                   #(dispatch! (conj (:done argument) %)))
    :http/cancel    (network/cancel! argument)
    :timer/start    (js/setTimeout #(dispatch! (:action argument))
                                   (:after-ms argument))
    :storage/save   (save! dispatch! argument)
    :storage/remove (storage/remove! argument)
    :route/go       (go! dispatch! argument)
    :focus/on       (focus-on! argument)
    :camera/start   (start-camera! dispatch! argument)
    :camera/stop    (camera/stop! argument)))

(defn- draw!
  []
  (let [title (frame/title @state)]
    (replicant/render (js/document.getElementById "app") (frame/view @state))
    (when-not (= title (.-title js/document))
      (set! (.-title js/document) title))))

(defn- run-next!
  [dispatch!]
  (let [action (first (:actions @waiting))]
    (swap! waiting update :actions subvec 1)
    (let [next-state (swap! state program/step (world) action)]
      ;; Drawn first: an effect may be about something that is only now there.
      (draw!)
      (run! #(perform! dispatch! %) (:effects next-state)))))

(defn- dispatch!
  [action]
  (swap! waiting update :actions conj action)
  (when-not (:running? @waiting)
    (swap! waiting assoc :running? true)
    (try
      (while (seq (:actions @waiting))
        (run-next! dispatch!))
      (finally
        (swap! waiting assoc :running? false)))))

;; What a person does.

(defn- on-event!
  [^js/Event happened [kind :as action]]
  (let [event-type (.-type happened)
        element    (.-currentTarget happened)]
    (when (and (= "click" event-type) (event/file-field? element))
      ;; The same file, now corrected, is a new choice.
      (set! (.-value element) ""))
    (cond
      (= :route/follow kind)
      (when (event/plain-click? happened)
        (.preventDefault happened)
        (dispatch! action))

      (= "submit" event-type)
      (do
        (.preventDefault happened)
        (dispatch! (event/completed action happened)))

      ;; The browser never closes a window by itself: the program does.
      (= "cancel" event-type)
      (when (event/about-itself? happened)
        (.preventDefault happened)
        (dispatch! action))

      :else
      (dispatch! (event/completed action happened)))))

(defn- on-life!
  "Something was drawn for the first time, or left the page."
  [node [kind :as action]]
  (case kind
    :dialog/opened (dialog/open! node)
    :dialog/closed (dialog/give-focus-back! node)
    (dispatch! action)))

(defn- on-action!
  [{:replicant/keys [trigger dom-event node]} action]
  ;; No default: an unknown trigger is a defect and must fail.
  (case trigger
    :replicant.trigger/dom-event  (on-event! dom-event action)
    :replicant.trigger/life-cycle (on-life! node action)))

(defn- listen!
  []
  (let [come-back! #(when (= "visible" (.-visibilityState js/document))
                      (dispatch! [:site/return]))]
    (js/window.addEventListener "popstate"
                                #(dispatch! [:route/show
                                             (.-pathname js/location)]))
    (js/document.addEventListener "visibilitychange" come-back!)
    (js/window.addEventListener "online" come-back!)))

(defn- keep-site!
  "The browser only accepts it in a safe address. Without it, the site works the
   same with a network."
  []
  (when (and (not goog.DEBUG) (exists? js/navigator.serviceWorker))
    (.catch (js/navigator.serviceWorker.register worker-path)
            (constantly nil))))

(defn ^:dev/after-load redraw!
  "Draws the page again after the code changed."
  []
  (draw!))

(defn start!
  "Opens the site at the address of the browser."
  []
  (replicant/set-dispatch! on-action!)
  (listen!)
  (swap! state assoc :camera? (camera/readable?))
  (dispatch! [:site/open (.-pathname js/location)])
  (keep-site!))
