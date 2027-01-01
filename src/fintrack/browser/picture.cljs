(ns fintrack.browser.picture
  "Makes the picture of a receipt small enough to be kept.")

(def ^:private longest-side 1600)

(def ^:private jpeg "image/jpeg")

(def ^:private quality 0.8)

(defn- scaled
  [scale length]
  (max 1 (js/Math.round (* scale length))))

(defn- redrawn
  [^js/ImageBitmap picture]
  (let [width   (.-width picture)
        height  (.-height picture)
        scale   (min 1 (/ longest-side (max width height)))
        canvas  (js/OffscreenCanvas. (scaled scale width) (scaled scale height))
        context (.getContext canvas "2d")]
    ;; A JPEG has no transparency.
    (set! (.-fillStyle context) "white")
    (.fillRect context 0 0 (.-width canvas) (.-height canvas))
    (.drawImage context picture 0 0 (.-width canvas) (.-height canvas))
    (.close picture)
    (.convertToBlob canvas #js {:type jpeg :quality quality})))

(defn shrunk
  "Returns the promise of a smaller picture, or of the same file when it is not
   a picture that the browser reads: the services tell whether they accept it.
   - file: the file"
  [^js/File file]
  (if (.startsWith (.-type file) "image/")
    (-> (js/createImageBitmap file)
        (.then redrawn)
        (.catch (constantly file)))
    (js/Promise.resolve file)))
