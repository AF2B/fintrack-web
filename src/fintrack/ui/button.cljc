(ns fintrack.ui.button
  "Buttons of the design system. What one does is an action, or nil when it
   sends the form around it.")

(def ^:private kind->class
  {;; What a person most likely came to do.
   :primary   "button-primary"
   :secondary nil
   ;; Something that loses data.
   :danger    "button-danger"
   ;; An action beside a value, such as the ones of a line of a table.
   :quiet     "button-quiet"})

(defn view
  "Draws a button.
   - button: a map of its `:kind`, its `:label`, its `:action` and whether it is
     `:disabled?`. When the label needs its surroundings, who does not see them
     hears what it is `:about` after it, or another name, `:named`"
  [button]
  (let [{:keys [kind label action disabled? about named]} button]
    [:button
     (cond-> {:type     (if action "button" "submit")
              :class    (filterv some? ["button" (kind->class kind)])
              :disabled (boolean disabled?)}
       about  (assoc :aria-label (str label " " about))
       named  (assoc :aria-label named)
       action (assoc :on {:click action}))
     label]))

(defn primary
  "Draws the button of what a person most likely came to do.
   - label: what it says
   - action: what it does"
  [label action]
  (view {:kind   :primary
         :label  label
         :action action}))

(defn secondary
  "Draws a usual button.
   - label: what it says
   - action: what it does"
  [label action]
  (view {:kind   :secondary
         :label  label
         :action action}))

(defn quiet
  "Draws a button beside a value, such as the ones of a line of a table.
   - label: what it says
   - about: the value, for who does not see the line, or nil
   - action: what it does"
  [label
   about
   action]
  (view {:kind   :quiet
         :label  label
         :about  about
         :action action}))

(defn submit
  "Draws the button that sends the form around it.
   - label: what it says
   - disabled?: whether it is being sent"
  [label disabled?]
  (view {:kind      :primary
         :label     label
         :disabled? disabled?}))
