(ns fintrack.ui.table
  "Tables, described by their columns. On a phone each line becomes a block,
   with the title of the column beside each value.

   A column is a map of its `:title`, of its `:cell`, which draws the value of a
   line, and of the `:class` of its cells. It may have a `:head` in the place of
   the title. The title is on the side of the values when it is `:aligned?`, and
   a `:heading?` is the value that names the line. Its `:label` says when a
   phone shows the title beside the value: `:always`, `:never`, or by default
   when it is not the first one, which is clear by itself."
  (:require
   [fintrack.ui.words :as words]))

(defn text
  "Describes a column with a value of a few words, which never breaks.
   - title: its title
   - cell: draws the value of a line"
  [title cell]
  {:title title
   :cell  cell})

(defn words
  "Describes a column with a text that a person wrote, of any size.
   - title: its title
   - cell: draws the value of a line"
  [title cell]
  (assoc (text title cell) :class "table-words"))

(defn number
  "Describes a column with a number.
   - title: its title
   - cell: draws the value of a line"
  [title cell]
  (assoc (text title cell)
         :class "table-number"
         :aligned? true))

(defn date
  "Describes a column with a day.
   - title: its title
   - cell: draws the value of a line"
  [title cell]
  (assoc (text title cell) :class "table-date"))

(defn muted
  "Describes a column with a value that matters less.
   - title: its title
   - cell: draws the value of a line"
  [title cell]
  (assoc (text title cell) :class "table-muted"))

(defn heading
  "Describes the column that names the line.
   - title: its title
   - cell: draws the value of a line"
  [title cell]
  (assoc (text title cell) :heading? true))

(defn actions
  "Describes the column with what a person does with a line.
   - cell: draws the buttons of a line, in a list"
  [cell]
  (assoc (text words/actions cell)
         :class "table-actions"
         :aligned? true
         :label :never))

(defn- titled?
  [position {:keys [label]}]
  (case label
    :always true
    :never  false
    nil     (pos? position)))

(defn- title-cell
  [{:keys [title head aligned?]
    :as   column}]
  [:th
   (cond-> {:scope "col"}
     aligned? (assoc :class (:class column)))
   (or head title)])

(defn- value-cell
  [line
   position
   {:keys [title cell heading?]
    :as   column}]
  [(if heading? :th :td)
   (cond-> {}
     (:class column)           (assoc :class (:class column))
     heading?                  (assoc :scope "row")
     (titled? position column) (assoc :data-label title))
   (cell line)])

(defn view
  "Draws a table.
   - look: a map of `:key-of`, what tells one line from another, and, when they
     are not the usual ones, the classes of the `:frame` and of the `:table`,
     and `:class-of`, which returns the class of a line or nil
   - columns: the columns
   - lines: the lines"
  [look
   columns
   lines]
  (let [{:keys [key-of frame table class-of]} look
        columns                               (filterv some? columns)]
    [:div {:class (or frame "table-frame")}
     [:table {:class (or table "table")}
      [:thead (into [:tr] (map title-cell) columns)]
      (into [:tbody]
            (map (fn [line]
                   (into [:tr
                          {:replicant/key (key-of line)
                           :class         (when class-of
                                            (class-of line))}]
                         (map-indexed (partial value-cell line))
                         columns)))
            lines)]]))

(defn stacked
  "Draws a table whose lines become blocks on a phone.
   - key-of: what tells one line from another
   - columns: the columns
   - lines: the lines"
  [key-of
   columns
   lines]
  (view {:key-of key-of
         :table  ["table" "table-stacked"]}
        columns
        lines))

(defn scrolling
  "Draws a table that scrolls sideways when it does not fit.
   - key-of: what tells one line from another
   - columns: the columns
   - lines: the lines"
  [key-of
   columns
   lines]
  (view {:key-of key-of} columns lines))

(defn tall
  "Draws a long table, which scrolls by itself under its titles.
   - key-of: what tells one line from another
   - columns: the columns
   - lines: the lines"
  [key-of
   columns
   lines]
  (view {:key-of key-of
         :frame  ["table-frame" "table-tall"]}
        columns
        lines))
