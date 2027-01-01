(ns fintrack.page.journal.journey
  "The days that a person chose to look at, as the browser reports them, also
   while a person types one: a map of `:on`, nil until they choose it, and of
   `:until`, empty for now."
  (:require
   [fintrack.value.calendar :as calendar]))

(def start
  "Before a person chooses anything."
  {:on    nil
   :until ""})

(defn instants
  "Returns the `:instants` to compare, or the `:problem` with the days. The
   first one is usually yesterday.
   - journey: the days
   - options: the day of `:today`, the day when the journal starts,
     `:known-since`, and the `:month` to look at"
  [journey options]
  (let [{:keys [on until]}                journey
        {:keys [today known-since month]} options
        usual                             (calendar/latest
                                           known-since
                                           (calendar/day-before today))
        day                               (if on
                                            (calendar/parse-day on)
                                            usual)
        last-day                          (calendar/parse-day until)]
    (cond
      (nil? day)
      {:problem "Escolha um dia."}

      (calendar/before? day known-since)
      {:problem (str "As alterações são guardadas desde "
                     (calendar/display-day known-since)
                     ". Escolha esse dia ou um depois dele.")}

      (= "" until)
      {:instants {:month month
                  :on    day
                  :until nil}}

      (nil? last-day)
      {:problem "Escolha um dia."}

      (calendar/before? last-day day)
      {:problem "O segundo dia vem antes do primeiro."}

      :else
      {:instants {:month month
                  :on    day
                  :until last-day}})))
