/** Texts of the prices of what a person buys. */
export const PRICE_TEXTS = {
  title: 'Preços',
  basket: 'Sua inflação',
  explanation: (count: number) =>
    `A mesma cesta, com ${count === 1 ? 'o produto' : `os ${count} produtos`} que você comprou em dias diferentes nos últimos 12 meses.`,
  change: 'Variação',
  before: 'Custava',
  now: 'Custa hoje',
  products: 'Produtos',
  product: 'Produto',
  times: 'Compras',
  first: 'Primeiro preço',
  latest: 'Último preço',
  cheapest: 'Mais barato em',
  empty: 'Nenhum cupom ainda. Leia o QR code de uma compra para começar.',
  noBasket: 'Leia o cupom de outra compra: a comparação começa quando um produto se repete.',
} as const
