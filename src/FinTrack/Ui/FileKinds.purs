-- | The kinds of file that each part of the site reads, as a file field writes them.
module FinTrack.Ui.FileKinds
  ( backup
  , coupon
  , receipt
  , sheet
  , statement
  ) where

sheet :: String
sheet = ".xlsx,.xlsm,.xls,.ods,.csv,.tsv,.txt"

statement :: String
statement = ".ofx,.xlsx,.xlsm,.xls,.ods,.csv,.tsv,.txt"

backup :: String
backup = ".json,.edn"

coupon :: String
coupon = ".html,.htm,.xml"

receipt :: String
receipt = "image/jpeg,image/png,image/webp,application/pdf"
