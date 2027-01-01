(ns fintrack.value.calendar
  "Days, such as `2026-04-30`, and months of a year, such as `2026-04`. Both
   are texts, which sort as the calendar does."
  #?(:clj (:import
           (java.time Instant ZoneId)
           (java.time.format DateTimeFormatter DateTimeParseException))))

#?(:clj (set! *warn-on-reflection* true))

(def ^:private day-pattern
  #"^(\d{4})-(0[1-9]|1[0-2])-(0[1-9]|[12]\d|3[01])$")

(def ^:private month-pattern #"^(\d{4})-(0[1-9]|1[0-2])$")

(def ^:private months-per-year 12)

(def ^:private month-size (count "2026-04"))

(def ^:private year-size (count "2026"))

(def ^:private month-lengths [31 28 31 30 31 30 31 31 30 31 30 31])

(def ^:private february 2)

(def ^:private month-names
  ["janeiro" "fevereiro" "março" "abril" "maio" "junho" "julho" "agosto"
   "setembro" "outubro" "novembro" "dezembro"])

(def ^:private short-name-size 3)

(defn- leap-year?
  [year]
  (and (zero? (rem year 4))
       (or (pos? (rem year 100))
           (zero? (rem year 400)))))

(defn- length-of-month
  [year month]
  (if (and (= february month) (leap-year? year))
    29
    (nth month-lengths (dec month))))

(defn- numbers
  [pattern text]
  (mapv parse-long (rest (re-matches pattern text))))

(defn day?
  "Whether a text is a day that exists.
   - text: the text"
  [text]
  (let [[year month day] (numbers day-pattern text)]
    (boolean (and day (<= day (length-of-month year month))))))

(defn month?
  "Whether a text is a month.
   - text: the text"
  [text]
  (boolean (re-matches month-pattern text)))

(defn parse-day
  "Reads a day as a date field writes it, or nil when it does not exist.
   - text: the text"
  [text]
  (when (day? text)
    text))

(defn parse-month
  "Reads a month as a month field writes it, or nil when it is not one.
   - text: the text"
  [text]
  (when (month? text)
    text))

(defn moment?
  "Whether a text is an instant, such as `2026-04-30T13:30:00Z`.
   - text: the text"
  [text]
  #?(:clj  (try
             (some? (Instant/parse text))
             (catch DateTimeParseException _
               false))
     :cljs (not (js/Number.isNaN (js/Date.parse text)))))

(defn before?
  "Whether a day comes before another one. It also compares months.
   - one: the first day
   - other: the other one"
  [one other]
  (neg? (compare one other)))

(defn latest
  "Returns the one of two days that comes last.
   - one: a day
   - other: another day"
  [one other]
  (if (before? one other) other one))

(defn month-of
  "Returns the month of a day.
   - day: the day"
  [day]
  (subs day 0 month-size))

(defn day-of-month
  "Returns the number of a day in its month.
   - day: the day"
  [day]
  (parse-long (subs day (inc month-size))))

(defn first-day
  "Returns the first day of a month.
   - month: the month"
  [month]
  (str month "-01"))

(defn- two-digits
  [number]
  (if (< number 10)
    (str "0" number)
    (str number)))

(defn add-months
  "Returns the month that comes some months later.
   - howmany: how many, negative to go back
   - month: the month"
  [howmany month]
  (let [[year number] (numbers month-pattern month)
        months        (+ (* year months-per-year) (dec number) howmany)]
    (str (quot months months-per-year)
         "-"
         (two-digits (inc (rem months months-per-year))))))

(defn day-before
  "Returns the day before another one.
   - day: the day"
  [day]
  (let [number (day-of-month day)]
    (if (< 1 number)
      (str (month-of day) "-" (two-digits (dec number)))
      (let [month          (add-months -1 (month-of day))
            [year previous] (numbers month-pattern month)]
        (str month "-" (two-digits (length-of-month year previous)))))))

(defn position
  "Returns the place of a day in a drawing: equal distances are equal times.
   - day: the day"
  [day]
  (let [[year month number] (numbers day-pattern day)
        before              (dec year)]
    (+ (* before 365)
       (quot before 4)
       (- (quot before 100))
       (quot before 400)
       (reduce + (map #(length-of-month year %) (range 1 month)))
       number)))

(defn display-day
  "Writes a day, such as `30/04/2026`.
   - day: the day"
  [day]
  (str (subs day (inc month-size))
       "/"
       (subs day (inc year-size) month-size)
       "/"
       (subs day 0 year-size)))

(defn display-month
  "Writes a month, such as `abril de 2026`.
   - month: the month"
  [month]
  (let [[year number] (numbers month-pattern month)]
    (str (nth month-names (dec number)) " de " year)))

(defn display-short-month
  "Writes a month in few letters, such as `abr. de 26`.
   - month: the month"
  [month]
  (let [[_ number] (numbers month-pattern month)]
    (str (subs (nth month-names (dec number)) 0 short-name-size)
         ". de "
         (subs month 2 year-size))))

(defn display-moment
  "Writes an instant as the clock of this computer shows it, such as
   `30/04/2026, 10:30`.
   - moment: the instant"
  [moment]
  #?(:clj  (.format (.atZone (Instant/parse moment) (ZoneId/systemDefault))
                    (DateTimeFormatter/ofPattern "dd/MM/yyyy, HH:mm"))
     :cljs (let [date (js/Date. moment)]
             (str (two-digits (.getDate date))
                  "/"
                  (two-digits (inc (.getMonth date)))
                  "/"
                  (.getFullYear date)
                  ", "
                  (two-digits (.getHours date))
                  ":"
                  (two-digits (.getMinutes date))))))
