# Changelog

What each version brought. The newest one comes first.

## v80 (2027-01-01)

- The site is written in ClojureScript, with the same pages, the same texts and the same look
- A list that arrives while the focus is on a button of its window does not take the focus away
- Nothing comes from npm anymore: neither the program nor its tools

## v79 (2027-01-01)

- The site opens without a network, and takes new entries: they wait in the browser and are sent when the network is back, each one recorded once
- An entry that the services refuse, such as one of a closed month, stays in the sheet with the reason, to be changed or discarded
- What waits belongs to who wrote it: nobody else who signs in on the same browser sends it
- Leaving the site erases what the browser remembered of the person, except what still waits

## v78 (2027-01-01)

- A new page, Alterações, shows a month as it was on any day, beside how it is now or was on another day, and what changed between them
- The same page lists everything that changed the entries, and undoes any of it

## v77 (2027-01-01)

- Prices has a shopping list: it tells in which store the list costs less, or how to divide it between two, with the cost of each trip
- The list stays in the browser, for the person to have it in the store

## v76 (2027-01-01)

- Prices shows the inflation of the person beside the official one, and the products that weigh the most on it
- With few repeated purchases the page says so, instead of showing a number that means nothing

## v75 (2027-01-01)

- The sheet of the month opens with how much can be spent today, and touching the number shows the whole account

## v74 (2026-12-31)

- The site is written in PureScript with Halogen, with the same pages, the same addresses and the same look
- A page that failed no longer freezes the site when a person goes to another page
- A day that does not exist, such as 31/04, is refused before it is sent
- The tests run every flow in a simulated browser, and read and write back the answers that the services give
- Four pipelines check the format, the tests, the documentation and the security, without any secret
- The program of the platform serves the site: the container with nginx is gone

## v73 (2026-12-26)

- Amount to pay a statement comes from the ledger

## v72 (2026-12-26)

- Simulator refuses a change in the past

## v71 (2026-12-26)

- A month that does not exist is refused

## v70 (2026-12-26)

- Only a link of a tax office can be opened

## v69 (2026-12-26)

- Fiscal coupons, prices of each product and marks in the simulator

## v68 (2026-12-26)

- Simulator of decisions

## v67 (2026-12-26)

- Upcoming expenses name their account

## v66 (2026-12-26)

- Removed accounts and categories say so in the lists

## v65 (2026-12-26)

- Repeating an entry keeps what was typed

## v64 (2026-12-26)

- The last entry of a month can be taken back

## v63 (2026-12-26)

- Break long words instead of scrolling the page

## v62 (2026-12-26)

- Show what every month has at least

## v61 (2026-12-26)

- Correct a recorded transfer

## v60 (2026-12-26)

- Suggest the category while an entry is written

## v59 (2026-12-26)

- Show what changed since the month before

## v58 (2026-12-26)

- Show the usual spending while a limit is chosen

## v57 (2026-12-26)

- Show the totals and open the entries behind a budget

## v56 (2026-12-26)

- Create the accounts that only the file knows

## v55 (2026-12-26)

- Show the entries of each card statement

## v54 (2026-12-26)

- Repeat an entry every month from its window

## v53 (2026-12-26)

- Open the entries of a category from the summary

## v52 (2026-12-26)

- Let a person choose the order of the entries

## v51 (2026-12-26)

- Show the contributions of a goal and take one back

## v50 (2026-12-26)

- Start a new entry from one that exists

## v49 (2026-12-26)

- Search the entries of every month

## v48 (2026-12-26)

- Keep the account that the file names in the review

## v47 (2026-12-26)

- Fix the confirmation text, the focus of the months, the payment of a card and the cache of missing files

## v46 (2026-12-25)

- The labels of the chart never overlap

## v45 (2026-12-25)

- Failures and imports are told clearly

## v44 (2026-12-25)

- Older debt of a card is no longer hidden

## v43 (2026-12-25)

- Scheduled payments count, and every table fits a phone

## v42 (2026-12-25)

- Every table fits a phone

## v41 (2026-12-25)

- The entries fit small screens

## v40 (2026-12-25)

- Entries with the same description are told apart

## v39 (2026-12-25)

- Overdue statements stay until they are paid

## v38 (2026-12-25)

- The account wherever an entry is read

## v37 (2026-12-25)

- Statements that are about to be due

## v36 (2026-12-25)

- Families that share the same data

## v35 (2026-12-25)

- Receipts of the entries

## v34 (2026-12-25)

- Statements of a credit card

## v33 (2026-12-25)

- Accounts and transfers

## v32 (2026-12-25)

- Follow a subject with tags

## v31 (2026-12-25)

- Keep the names of the bars readable on a phone

## v30 (2026-12-25)

- Change or delete several entries at once

## v29 (2026-12-25)

- Show the final balance of the forecast without scrolling on a phone

## v28 (2026-12-25)

- Let a person install the site on a phone

## v27 (2026-12-25)

- Compare one year of the history with another

## v26 (2026-12-25)

- Keep the undo of a deletion on the screen

## v25 (2026-12-25)

- Show the balance forecast and the expenses of the next days

## v24 (2026-12-25)

- Undo the deletion of an entry

## v23 (2026-12-25)

- Accept OFX and LibreOffice files

## v22 (2026-12-25)

- Copy the limits of an earlier month

## v21 (2026-12-25)

- Review a bank statement before recording it in the open months

## v20 (2026-12-25)

- Import any spreadsheet and offer the new categories

## v19 (2026-12-25)

- Keep the focus near a line that was removed

## v18 (2026-12-25)

- Send a file again after it is corrected

## v17 (2026-12-25)

- Name the tab of each page and give the focus back after a window

## v16 (2026-12-25)

- Confirmations that never act twice

## v15 (2026-12-25)

- Forms that can be sent again without duplicating

## v14 (2026-12-25)

- Pages that survive a failed refresh

## v13 (2026-12-25)

- - Even rows of numbers and dark native controls

## v12 (2026-12-25)

- - Container image, with the gateway behind the same address

## v11 (2026-12-25)

- - Backup and restore, old versions included

## v10 (2026-12-25)

- - PDF reports

## v9 (2026-12-25)

- - Closed months, imported files and their comparison

## v8 (2026-12-25)

- - Monthly budgets, with a warning on the first page

## v7 (2026-12-25)

- - Goals, contributions and their Excel files

## v6 (2026-12-25)

- - Charts of the month

## v5 (2026-12-25)

- - Recurring entries

## v4 (2026-12-25)

- - Installment plans

## v3 (2026-12-25)

- - Custom categories, and clearing the open months

## v2 (2026-12-25)

- - Entries of a month, with totals and filters

## v1 ()

- docs: add anchor readme pointing to the GitLab repository
