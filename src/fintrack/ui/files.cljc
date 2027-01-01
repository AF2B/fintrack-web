(ns fintrack.ui.files
  "The kinds of file that each field accepts.")

(def sheet
  "A spreadsheet, of any program."
  ".xlsx,.xlsm,.xls,.ods,.csv,.tsv,.txt")

(def statement
  "What a bank gives, or a spreadsheet."
  (str ".ofx," sheet))

(def backup
  "A backup of this version, or of the old ones."
  ".json,.edn")

(def coupon
  "The page of a tax office, or the file of an invoice."
  ".html,.htm,.xml")

(def receipt
  "A picture or a document."
  "image/jpeg,image/png,image/webp,application/pdf")
