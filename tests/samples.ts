/** Answers of the services with synthetic data, to build a test on. */

export const CATEGORIES = [
  { id: 'moradia', label: 'Moradia', icon: '🏠', removed: false },
  { id: 'lazer', label: 'Lazer', icon: '🎮', removed: false },
  { id: 'salario', label: 'Salário', icon: '💰', income: true, removed: false },
  { id: 'custom-1', label: 'Antiga', icon: '🏷️', removed: true },
]

export const RENT = {
  id: 'rent',
  description: 'Aluguel',
  category: 'moradia',
  direction: 'saida',
  amount_cents: 150_000,
  date: '2026-04-06',
  note: 'casa',
}

export const SALARY = {
  id: 'salary',
  description: 'Salário',
  category: 'lazer',
  direction: 'entrada',
  amount_cents: 500_000,
  date: '2026-04-05',
  note: '',
  installment: { plan_id: 'plan', number: 1, count: 3 },
}

export const SHEET = {
  month: '2026-04',
  closed: false,
  transactions: [SALARY, RENT],
  count: 2,
  summary: {
    income_cents: 500_000,
    expense_cents: 150_000,
    balance_cents: 350_000,
    spending_rate_bp: 3000,
  },
  spending: [{ category: 'moradia', total_cents: 150_000, share_bp: 10_000 }],
  tags: [{ tag: 'férias', count: 1, income_cents: 0, expense_cents: 150_000 }],
  balance: [
    { date: '2026-04-05', balance_cents: 500_000 },
    { date: '2026-04-06', balance_cents: 350_000 },
  ],
}

export const EMPTY_SHEET = {
  month: '2026-03',
  closed: false,
  transactions: [],
  count: 0,
  summary: { income_cents: 0, expense_cents: 0, balance_cents: 0, spending_rate_bp: 0 },
  spending: [],
  tags: [],
  balance: [],
}

const [HOUSING, LEISURE] = CATEGORIES

export const BUDGETS = {
  month: '2026-04',
  budgets: [
    {
      category: HOUSING,
      limit_cents: 140_000,
      spent_cents: 150_000,
      remaining_cents: -10_000,
      used_bp: 10_714,
      status: 'over',
    },
    {
      category: LEISURE,
      limit_cents: 0,
      spent_cents: 0,
      remaining_cents: 0,
      used_bp: 0,
      status: 'none',
    },
  ],
  summary: {
    limit_cents: 140_000,
    spent_cents: 150_000,
    remaining_cents: -10_000,
    used_bp: 10_714,
    unplanned_cents: 2500,
  },
}

export const UPCOMING = {
  days: 7,
  expenses: [
    { ...RENT, recorded: true },
    { ...RENT, description: 'Internet', amount_cents: 12_000, date: '2026-04-08', recorded: false },
  ],
}

export const FORECAST = {
  starting_cents: 100_000,
  months: [
    { month: '2026-04', summary: SHEET.summary, accumulated_cents: 450_000 },
    { month: '2026-05', summary: EMPTY_SHEET.summary, accumulated_cents: 450_000 },
  ],
}

/** Nothing before to compare with. */
export const NO_CHANGES = {
  previous_month: '2026-03',
  until: null,
  expense: { total_cents: 150_000, previous_cents: 0, difference_cents: 150_000 },
  categories: [],
}

/** What the page of entries asks for. */
export const HOME = {
  'GET /months': { current: '2026-04', months: ['2026-04', '2026-03'] },
  'GET /categories': CATEGORIES,
  'GET /transactions?month=2026-04': SHEET,
  'GET /transactions?month=2026-03': EMPTY_SHEET,
  'GET /transactions/upcoming': { ...UPCOMING, expenses: [] },
  'GET /months/2026-04/changes': NO_CHANGES,
  'GET /months/2026-03/changes': NO_CHANGES,
  'GET /budgets/2026-04': BUDGETS,
  'GET /budgets/2026-03': { ...BUDGETS, budgets: BUDGETS.budgets.slice(1) },
}

export const PLANS = {
  plans: [
    {
      id: 'course',
      description: 'Curso',
      category: 'lazer',
      total_cents: 100_000,
      count: 3,
      paid_count: 1,
      remaining_count: 2,
      remaining_cents: 66_667,
      next_month: '2026-05',
      next_amount_cents: 33_333,
    },
  ],
  committed_cents: 66_667,
  committed_soon_cents: 66_667,
  soon_months: 3,
}

export const RECURRING = [
  {
    id: 'internet',
    description: 'Internet',
    category: 'moradia',
    direction: 'saida',
    amount_cents: 12_000,
    note: '',
    day: 5,
    last_month: null,
  },
]

/** What the page of commitments asks for. */
export const COMMITMENTS = {
  'GET /months': HOME['GET /months'],
  'GET /categories': CATEGORIES,
  'GET /installment-plans': PLANS,
  'GET /recurring': RECURRING,
  'GET /recurring/summary': {
    income_cents: 500_000,
    expense_cents: 12_000,
    balance_cents: 488_000,
    spending_rate_bp: 240,
  },
  'GET /months/forecast': FORECAST,
}

export const TRIP = {
  id: 'trip',
  name: 'Viagem',
  kind: 'compra',
  target_cents: 600_000,
  saved_cents: 60_000,
  monthly_cents: 20_000,
  deadline: '2027-12',
  created_on: '2026-04-01',
  remaining_cents: 540_000,
  progress_bp: 1000,
  months_left: 20,
  projected_month: '2029-03',
  required_monthly_cents: 27_000,
  status: 'at_risk',
}

export const GOALS = {
  goals: [TRIP],
  summary: {
    count: 1,
    completed: 0,
    at_risk: 1,
    target_cents: 600_000,
    saved_cents: 60_000,
    remaining_cents: 540_000,
    monthly_cents: 20_000,
    progress_bp: 1000,
  },
}

export const HISTORY = {
  archives: [
    {
      id: 'closed',
      name: '2026-02.xlsx',
      origin: 'fechamento',
      month: '2026-02',
      registered_on: '2026-03-01',
      summary: SHEET.summary,
      count: 2,
    },
    {
      id: 'file',
      name: 'banco.xlsx',
      origin: 'importacao',
      month: null,
      registered_on: '2026-03-02',
      summary: SHEET.summary,
      count: 2,
    },
  ],
  months: [
    {
      month: '2026-01',
      summary: { ...SHEET.summary, income_cents: 0, spending_rate_bp: 0 },
      spending: [{ category: 'lazer', total_cents: 150_000, share_bp: 10_000 }],
      accumulated_cents: -150_000,
    },
    {
      month: '2026-02',
      summary: SHEET.summary,
      spending: SHEET.spending,
      accumulated_cents: 200_000,
    },
  ],
  years: [
    {
      year: 2026,
      month_count: 2,
      summary: SHEET.summary,
      monthly_income_cents: 250_000,
      monthly_expense_cents: 75_000,
    },
  ],
  summary: SHEET.summary,
  spending: [
    { category: 'lazer', total_cents: 150_000, share_bp: 5000 },
    { category: 'moradia', total_cents: 150_000, share_bp: 5000 },
  ],
  count: 4,
}
