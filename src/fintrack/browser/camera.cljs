(ns fintrack.browser.camera
  "Looks for the link of a QR code in the image of the camera.")

(def ^:private between-looks-ms
  "Short for a person, and light for a phone."
  200)

(def ^:private link-pattern
  "A coupon may have other codes, such as the one of a payment."
  #"(?i)^https?://.*")

(defonce ^:private id->closing (atom {}))

(defn readable?
  "Whether this browser reads codes."
  []
  (and (exists? js/BarcodeDetector)
       (some? (.-mediaDevices js/navigator))))

(defn- link-in
  [codes]
  (some (fn [code]
          (re-matches link-pattern (.-rawValue ^js code)))
        codes))

(defn- watch
  "Returns the promise of a link, or of nil when nobody looks anymore."
  [^js detector
   video
   signal]
  (if (.-aborted signal)
    (js/Promise.resolve nil)
    (-> (.detect detector video)
        (.then (fn [codes]
                 (or (link-in codes)
                     (-> (js/Promise. #(js/setTimeout % between-looks-ms))
                         (.then #(watch detector video signal)))))))))

(defn- stop-tracks!
  [^js/MediaStream stream]
  (run! #(.stop ^js/MediaStreamTrack %) (.getTracks stream)))

(defn- look
  [^js/HTMLVideoElement video
   signal
   ^js/MediaStream stream]
  (if (.-aborted signal)
    (js/Promise.resolve nil)
    (do
      (set! (.-srcObject video) stream)
      (-> (.play video)
          (.then #(watch (js/BarcodeDetector. #js {:formats #js ["qr_code"]})
                         video
                         signal))))))

(defn stop!
  "Closes the camera.
   - id: the element that shows the image"
  [id]
  (when-let [^js/AbortController closing (@id->closing id)]
    (swap! id->closing dissoc id)
    (.abort closing)))

(defn start!
  "Opens the camera until it sees a link.
   - id: the element that shows the image
   - found!: receives the link
   - failed!: runs when the browser does not open the camera"
  [id
   found!
   failed!]
  (let [closing (js/AbortController.)
        signal  (.-signal closing)
        video   (js/document.getElementById id)]
    (swap! id->closing assoc id closing)
    (-> (js/navigator.mediaDevices.getUserMedia
         #js {:video #js {:facingMode "environment"}})
        (.then (fn [stream]
                 (-> (look video signal stream)
                     (.finally #(stop-tracks! stream)))))
        (.then #(when (and % (not (.-aborted signal)))
                  (found! %))
               #(when-not (.-aborted signal)
                  (failed!))))))
