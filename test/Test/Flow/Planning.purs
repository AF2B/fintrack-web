-- | Goals, budgets and decisions that a person is trying out.
module Test.Flow.Planning (spec) where

import Prelude

import Data.Array as Array
import Data.Foldable (for_)
import Effect.Class (liftEffect)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Words.Budgets as Budgets
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import FinTrack.Words.Files as Files
import FinTrack.Words.Forms as Forms
import FinTrack.Words.Goals as Words
import FinTrack.Words.Home as Home
import FinTrack.Words.Simulation as Simulation
import Test.Json (edited, json)
import Test.Sample (goals, simulation)
import Test.Sample as Sample
import Test.Site (Answers, accepts, alert, answerNow, article, attach, button, choose, click, dialog, field, gone, has, hasNot, isDisabled, isInvalid, onSite, received, receivedOnly, refuses, refusesLines, region, row, savedFiles, sees, sentTo, text, untouched, value, write, (:=), (\>))
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual, shouldReturn)

spec :: Spec Unit
spec = do
  describe "goals" goalsSpec
  describe "budgets" budgets
  describe "simulator" simulator

goalsSpec :: Spec Unit
goalsSpec = do
  it "show how each one is going" $ onSite "/metas" goals \_ ->
    for_ [ "Em risco", "R$ 600,00 de R$ 6.000,00", "10%", "dezembro de 2027", "março de 2029" ]
      (has trip)

  it "need no deadline nor monthly amount" $
    onSite "/metas" (withGoal """{ "deadline": null, "projected_month": null, "monthly_cents": 0 }""") \_ -> do
      has trip Words.noDeadline
      has trip Words.noProjection
      hasNot trip Words.required

  it "take no money once they are completed" $
    onSite "/metas" (withGoal """{ "status": "completed", "remaining_cents": 0 }""") \_ -> do
      sees trip
      gone (button "Aportar Viagem")

  it "are created with empty amounts as zero" $
    onSite "/metas" (goals <> [ "POST /goals" := Sample.goal ]) \server -> do
      let form = dialog Words.add
      click (button Words.add)
      write "Reserva" (form \> field "Nome")
      write "muito" (form \> field "Valor alvo")
      click (form \> button Forms.save)
      isInvalid (form \> field "Valor alvo")
      write "10.000" (form \> field "Valor alvo")
      click (form \> button Forms.save)
      gone form
      receivedOnly server "POST /goals"
        [ json
            """{ "name": "Reserva", "kind": "reserva", "target_cents": 1000000,
                 "saved_cents": 0, "monthly_cents": 0 }"""
        ]

  it "tell which saved amount was seen, even after another one arrives" $
    onSite "/metas" (goals <> [ refuses "PUT /goals/trip" 409 "goal_changed" [] ]) \server -> do
      let form = dialog Words.edit
      click (button "Editar Viagem")
      -- Another tab puts money in the goal.
      answerNow server (withGoal """{ "saved_cents": 90000 }""")
      click (form \> button Forms.save)
      has (form \> alert) "O valor guardado mudou"
      has trip "R$ 900,00"
      click (form \> button Forms.save)
      let
        plan = json
          """{ "name": "Viagem", "kind": "compra", "target_cents": 600000, "saved_cents": 60000,
               "seen_saved_cents": 60000, "monthly_cents": 20000, "deadline": "2027-12" }"""
      receivedOnly server "PUT /goals/trip" [ plan, plan ]

  it "explain what is wrong with a plan" $
    onSite "/metas" (goals <> [ refuses "PUT /goals/trip" 422 "invalid_value" [ "deadline" ] ]) \_ -> do
      click (button "Editar Viagem")
      click (dialog Words.edit \> button Forms.save)
      sees (text (Fields.problem Deadline))

  it "list the contributions, and take one back after a confirmation" $
    onSite "/metas" (goals <> [ accepts "DELETE /goals/trip/contributions/second" ]) \server -> do
      click (button (Words.contributionsOf "Viagem"))
      click (button "Excluir o aporte de R$ 50,00, 10/04/2026")
      untouched server
      answerNow server
        [ "GET /goals/trip/contributions" := json """[{ "id": "first", "amount_cents": 20000, "date": "2026-03-10" }]""" ]
      click (dialog Words.deleteContributionTitle \> button Forms.delete)
      gone (row "10/04/2026")
      sees (row "10/03/2026")

  it "repeat a contribution that failed with the same identifier" $ onSite "/metas" goals \server -> do
    let form = dialog (Words.contributeTitle "Viagem")
    click (button "Aportar Viagem")
    value (form \> field "Valor") "200,00"
    click (form \> button Forms.save)
    sees (form \> alert)
    click (form \> button Forms.save)
    sees (form \> alert)
    attempts <- Array.filter ((_ == "PUT") <<< _.method) <$> sentTo server
    Array.length (Array.nub (map _.path attempts)) `shouldEqual` 1

  it "come from a file, after every line is right" $
    onSite "/metas" (goals <> [ refusesLines "POST /goals/file" badLines ]) \server -> do
      click (button Files.importSheet)
      isDisabled (button Files.send)
      attach [ "metas.xlsx" ] (field Files.file)
      click (button Files.send)
      has alert "Metas · linha 4 · Valor alvo"
      has alert "Envelopes · linha 9 · Mês"
      answerNow server [ accepts "POST /goals/file" ]
      click (button Files.send)
      gone (dialog Words.importTitle)

  it "are saved in a file" $ onSite "/metas" (goals <> [ "GET /goals/file" := json "null" ]) \_ -> do
    click (button Files.exportSheet)
    sees (button Files.exportSheet)
    liftEffect savedFiles `shouldReturn` [ Words.fileName ]
  where
  trip = article "Viagem"
  badLines = json
    """[{ "sheet": "Metas", "line": 4, "column": "Valor alvo" },
        { "sheet": "Envelopes", "line": 9, "column": "Mês" }]"""

withGoal :: String -> Answers
withGoal changes = goals <> [ "GET /goals" := Sample.goalsWith (edited changes Sample.goal) ]

budgets :: Spec Unit
budgets = do
  it "show what is left of each one" $ onSite "/metas" goals \_ -> do
    for_ [ "-R$ 100,00", "107,1%" ] (has (row "Moradia"))
    has (row "Lazer") Budgets.noLimit
    sees (text "R$ 25,00")

  it "tell what is usually spent while a limit is chosen" $ onSite "/metas" goals \_ -> do
    click (button "Definir Moradia")
    has (dialog (Budgets.setTitle "Moradia")) "costuma gastar R$ 1.234,56"
    click (button Forms.cancel)
    click (button "Definir Lazer")
    hasNot (dialog (Budgets.setTitle "Lazer")) "costuma gastar"

  for_ [ { typed: "1.500", cents: 150000 }, { typed: "", cents: 0 } ] \{ typed, cents } ->
    it ("are set to “" <> typed <> "”") $
      onSite "/metas" (goals <> [ accepts "PUT /budgets/2026-04/moradia" ]) \server -> do
        click (button "Definir Moradia")
        value (field "Limite do mês") "1.400,00"
        write typed (field "Limite do mês")
        click (button Forms.save)
        receivedOnly server "PUT /budgets/2026-04/moradia"
          [ json ("""{ "limit_cents": """ <> show cents <> "}") ]

  it "say when there is nothing to copy, and forget it in another month" $
    onSite "/metas" (goals <> [ refuses "POST /budgets/2026-04/copy" 409 "nothing_to_copy" [] ]) \_ -> do
      click (button Budgets.copy)
      has alert "Nenhum mês anterior"
      choose "março de 2026" (field Home.month)
      gone alert

simulator :: Spec Unit
simulator = do
  it "shows what is on its way before any change" $ onSite "/e-se" simulation \server -> do
    has (result \> row "Menor saldo") "R$ 1.000,00"
    sees (text Simulation.noChanges)
    receivedOnly server simulate
      [ json """{ "months": 12, "purchases": [], "monthly": [], "recurring": [], "settlements": [] }""" ]

  it "compares both futures, the statements and the goals once something is bought" $
    onSite "/e-se" simulation \server -> do
      buyPhone
      sees (text "Celular")
      has (result \> row "Fica no vermelho em") "Nunca maio de 2026"
      sees (row "Cartão 05/05/2026 R$ 70,00 R$ 320,00")
      sees (text Simulation.goalsLate)
      today <- liftEffect Calendar.today
      received server simulate $ json
        ( """{ "purchases": [{ "amount_cents": 300000, "installments": 12, "date": """
            <> show (Calendar.dayText today)
            <> "}] }"
        )

  it "ends a recurring entry when its new amount is empty" $ onSite "/e-se" simulation \server -> do
    click (button Simulation.changeRecurring)
    click (dialog Simulation.changeRecurring \> button Simulation.add)
    sees (text "Acaba em")
    received server simulate (json """{ "recurring": [{ "amount_cents": 0 }] }""")

  it "keeps one settlement of each plan, the last one" $ onSite "/e-se" simulation \server -> do
    for_ [ "100", "90" ] \amount -> do
      click (button Simulation.settle)
      write amount (dialog Simulation.settle \> field Simulation.settlementAmount)
      click (dialog Simulation.settle \> button Simulation.add)
      gone (dialog Simulation.settle)
    received server simulate (json """{ "settlements": [{ "amount_cents": 9000 }] }""")

  it "refuses months out of order or in the past" $ onSite "/e-se" simulation \_ -> do
    let form = dialog Simulation.everyMonth
    click (button Simulation.everyMonth)
    write "Freela" (form \> field "Descrição")
    write "500" (form \> field "Valor")
    write "2020-01" (form \> field "Último mês")
    click (form \> button Simulation.add)
    sees (form \> text (Fields.problem LastMonth))
    write "2020-01" (form \> field "A partir de")
    write "2020-02" (form \> field "Último mês")
    click (form \> button Simulation.add)
    sees (form \> text (Fields.problem FirstMonth))

  it "changes the daily spending, and takes the usual one back" $ onSite "/e-se" simulation \server -> do
    typeLiving "50"
    received server simulate (json """{ "living_cents": 5000 }""")
    typeLiving ""
    sees (text Simulation.noChanges)

  it "marks the change that no longer applies, and lets it be removed" $
    onSite "/e-se" (simulation <> [ refuses simulate 422 "invalid_value" [ "purchases[0]" ] ])
      \server -> do
        buyPhone
        sees (text "Não vale mais. Tire para ver o resultado.")
        answerNow server simulation
        click (button (Simulation.removeOf "Celular"))
        sees result
        sees (text Simulation.noChanges)
  where
  simulate = "POST /months/simulation"
  result = region Simulation.result
  buyPhone = do
    let form = dialog Simulation.buy
    click (button Simulation.buy)
    write "Celular" (form \> field "Descrição")
    write "3000" (form \> field "Valor")
    write "12" (form \> field "Parcelas")
    click (form \> button Simulation.add)
    gone form
  typeLiving amount = do
    let form = dialog Simulation.livingTitle
    click (button Simulation.changeLiving)
    write amount (form \> field "Valor")
    click (form \> button Simulation.add)
    gone form
