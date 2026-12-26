import { PRICE_TEXTS } from '../../constants/prices'
import type { Product } from '../../hooks/usePrices'
import { formatCents, formatChange, formatDate } from '../../lib/format'
import table from '../shared/Table.module.css'

/** Products, with the first price, the latest one and the cheapest store. */
export function ProductTable({ products }: { readonly products: readonly Product[] }) {
  return (
    <div className={table.frame}>
      <table className={`${table.table} ${table.stacked}`}>
        <thead>
          <tr>
            <th scope="col">{PRICE_TEXTS.product}</th>
            <th scope="col" className={table.number}>
              {PRICE_TEXTS.times}
            </th>
            <th scope="col" className={table.number}>
              {PRICE_TEXTS.first}
            </th>
            <th scope="col" className={table.number}>
              {PRICE_TEXTS.latest}
            </th>
            <th scope="col" className={table.number}>
              {PRICE_TEXTS.change}
            </th>
            <th scope="col">{PRICE_TEXTS.cheapest}</th>
          </tr>
        </thead>
        <tbody>
          {products.map((product) => (
            <ProductRow key={`${product.description} ${product.unit}`} product={product} />
          ))}
        </tbody>
      </table>
    </div>
  )
}

function ProductRow({ product }: { readonly product: Product }) {
  const { description, unit, days, first, latest, cheapest, changeBp } = product
  return (
    <tr>
      <td className={table.words}>
        {description} <span className={table.muted}>{unit}</span>
      </td>
      <td data-label={PRICE_TEXTS.times} className={table.number}>
        {days}
      </td>
      <td data-label={PRICE_TEXTS.first} className={table.number}>
        {formatCents(first.amountCents)}
        <span className={table.detail}>{formatDate(first.date)}</span>
      </td>
      <td data-label={PRICE_TEXTS.latest} className={table.number}>
        {formatCents(latest.amountCents)}
        <span className={table.detail}>{formatDate(latest.date)}</span>
      </td>
      <td data-label={PRICE_TEXTS.change} className={table.number}>
        {formatChange(changeBp)}
      </td>
      <td data-label={PRICE_TEXTS.cheapest} className={table.words}>
        <span>{cheapest.store}</span>
        <span className={table.detail}>{formatCents(cheapest.amountCents)}</span>
      </td>
    </tr>
  )
}
