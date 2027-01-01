(ns fintrack.ui.months
  "The choice of a month, beside the title of the pages that show only one."
  (:require
   [fintrack.ui.page :as page]
   [fintrack.ui.words :as words]
   [fintrack.value.calendar :as calendar]))

(defn picker
  "Draws the choice.
   - shown: the `:month` on the screen, and all the `:months`"
  [shown]
  (page/picker {:id      "picker-month"
                :label   words/month
                :chosen  (:month shown)
                :choices (map (fn [month]
                                {:value month
                                 :label (calendar/display-month month)})
                              (:months shown))
                :action  [:months/choose]}))
