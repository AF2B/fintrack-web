(ns fintrack.ui.download
  "A button that saves a file of the services, and says when it could not."
  (:require
   [fintrack.http :as http]
   [fintrack.state.task :as task]
   [fintrack.ui.button :as button]
   [fintrack.ui.page :as page]))

(defn view
  "Draws the button.
   - state: the state
   - download: its `:label`, the `:path` of the file in the services, and the
     `:name` that the browser suggests"
  [state download]
  (let [{:keys [label path]} download
        file-name            (:name download)
        task-id              [:download label]
        running?             (task/running? state task-id)]
    (page/joined
     (button/view {:kind      :secondary
                   :label     (if running? "Preparando…" label)
                   :disabled? running?
                   :action    [:task/run
                               task-id
                               {:request (assoc (http/sending :get path)
                                                :save-as file-name)}]})
     (page/failure (task/failure state task-id)))))
