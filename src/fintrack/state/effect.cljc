(ns fintrack.state.effect
  "What the program asks the browser to do. A handler is a function of the state
   that returns the next one, and what it asks for goes inside it, in order:

   - `[:action/dispatch action]` runs another action;
   - `[:http/send {:token :request :done}]` sends a request and runs the action
     `done` with the outcome at its end, which also has the `:token`;
   - `[:http/cancel token]` gives up on a request;
   - `[:timer/start {:after-ms :action}]` runs an action later;
   - `[:storage/save {:place :json :done}]` keeps a value in this browser. The
     action `done` has at its end whether the browser accepted it;
   - `[:storage/remove place]` forgets a value;
   - `[:route/go path]` shows another address;
   - `[:focus/on id]` moves the focus to an element;
   - `[:camera/start {:id :seen :failed}]` and `[:camera/stop id]` read QR
     codes.

   What a handler may know about the world is in `:world`: `:now`, in
   milliseconds, `:today`, a `:fresh-id` that nothing else has, and `:kept`, a
   function that reads a JSON of this browser by its place.")

(defn add
  "Asks for an effect.
   - state: the state
   - effect: the effect"
  [state effect]
  (update state :effects (fnil conj []) effect))

(defn dispatch
  "Asks for another action, right after this one.
   - state: the state
   - action: the action"
  [state action]
  (add state [:action/dispatch action]))

(defn save
  "Asks the browser to keep a value.
   - state: the state
   - place: where
   - json: the value
   - done: the action that is told whether the browser accepted it, or nil"
  [state
   place
   json
   done]
  (add state [:storage/save {:place place
                             :json  json
                             :done  done}]))

(defn kept
  "Returns a JSON that this browser keeps, or nil.
   - state: the state
   - place: where"
  [state place]
  ((get-in state [:world :kept]) place))

(defn today
  "Returns the day of the clock of this computer.
   - state: the state"
  [state]
  (get-in state [:world :today]))

(defn fresh-id
  "Returns an identifier that nothing else has. It is the same during a whole
   action.
   - state: the state"
  [state]
  (get-in state [:world :fresh-id]))

(defn send-request
  "Sends a request, which has a token of its own in `:last-token`.
   - state: the state
   - request: the request
   - done: the action that receives the outcome"
  [state
   request
   done]
  (let [token (inc (get state :last-token 0))]
    (-> state
        (assoc :last-token token)
        (add [:http/send {:token   token
                          :request request
                          :done    done}]))))
