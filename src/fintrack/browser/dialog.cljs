(ns fintrack.browser.dialog
  "Opens the windows over the page, and gives the focus back when they close.")

(defonce ^:private dialog->opener
  ;; What had the focus when each window opened, and what takes it when that is
  ;; gone.
  (js/WeakMap.))

(defn open!
  "Opens a window that was just drawn.
   - dialog: its element"
  [^js/HTMLDialogElement dialog]
  (let [opener (.-activeElement js/document)]
    (.set dialog->opener
          dialog
          {:opener opener
           :heir   (some-> opener (.closest "dialog, section"))})
    (.showModal dialog)))

(defn give-focus-back!
  "Gives the focus back after a window left the page.
   - dialog: its element"
  [dialog]
  (let [{:keys [opener heir]} (.get dialog->opener dialog)
        heir                  (if (some-> ^js/Element opener .-isConnected)
                                opener
                                heir)]
    (some-> ^js/HTMLElement heir (.focus #js {:preventScroll true}))))
