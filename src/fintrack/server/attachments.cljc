(ns fintrack.server.attachments
  "What proves an entry: the picture of a receipt, and the fiscal coupon, which
   has what was bought, item by item."
  (:require
   [fintrack.codec :as codec]
   [fintrack.http :as http]
   [fintrack.server.entries :as entries]))

(defn- receipt-path
  [entry-id]
  (str "/transactions/" entry-id "/receipt"))

(defn receipt-address
  "Returns where the browser finds the receipt of an entry.
   - entry-id: the entry"
  [entry-id]
  (http/address-of (receipt-path entry-id)))

(defn saving-receipt
  "Keeps the receipt of an entry. The camera of a phone takes several
   megabytes, so a picture is made smaller first, which also leaves out where it
   was taken.
   - entry-id: the entry
   - file: the picture or the document"
  [entry-id file]
  (assoc (http/sending :put (receipt-path entry-id))
         :file file
         :shrink? true))

(defn removing-receipt
  "Removes the receipt of an entry.
   - entry-id: the entry"
  [entry-id]
  (http/sending :delete (receipt-path entry-id)))

(def ^:private item
  (codec/object {:description      codec/text
                 :code             codec/text
                 :quantity-e4      codec/whole
                 :unit             codec/text
                 :unit-price-cents codec/whole
                 :total-cents      codec/whole}))

(def coupon
  "A fiscal coupon."
  (codec/object {:access-key  codec/text
                 :store       codec/text
                 :date        codec/day
                 :total-cents codec/whole
                 :items       (codec/many item)}))

(def matches
  "What the sheet has about a coupon: the entry that has it already, and the
   ones that may be of the same purchase."
  (codec/object {:recorded (codec/optional entries/transaction)
                 :similar  (codec/many entries/transaction)}))

(defn- reading-coupon-at
  [path]
  (assoc (http/reading path coupon) :method :post))

(defn reading-link
  "Reads the coupon of the link of a QR code.
   - link: the link"
  [link]
  (http/with-body (reading-coupon-at "/coupons/link")
    (codec/object {:link codec/text})
    {:link link}))

(defn reading-file
  "Reads a coupon from the page of a tax office, or from the file of an
   invoice.
   - file: the file"
  [file]
  (assoc (reading-coupon-at "/coupons/file") :file file))

(defn matching
  "Reads what the sheet has about a coupon.
   - found: the coupon"
  [found]
  (let [{:keys [access-key total-cents date]} found]
    (http/reading (http/with-query "/transactions/coupon-matches"
                    [["key" access-key]
                     ["total_cents" total-cents]
                     ["date" date]])
                  matches)))

(defn- coupon-path
  [entry-id]
  (str "/transactions/" entry-id "/coupon"))

(defn reading-coupon
  "Reads the coupon of an entry.
   - entry-id: the entry"
  [entry-id]
  (http/reading (coupon-path entry-id) coupon))

(defn saving-coupon
  "Keeps the coupon of an entry.
   - entry-id: the entry
   - found: the coupon"
  [entry-id found]
  (http/with-body (http/sending :put (coupon-path entry-id)) coupon found))

(defn removing-coupon
  "Removes the coupon of an entry.
   - entry-id: the entry"
  [entry-id]
  (http/sending :delete (coupon-path entry-id)))
