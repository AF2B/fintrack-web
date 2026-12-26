import { COUPON_TEXTS } from '../../constants/coupons'
import type { CouponItem } from '../../hooks/useCoupons'
import { formatCents, formatQuantity } from '../../lib/format'
import table from '../shared/Table.module.css'

/** Everything that was bought, one item per line. */
export function CouponItems({ items }: { readonly items: readonly CouponItem[] }) {
  return (
    <div className={table.frame}>
      <table className={`${table.table} ${table.stacked}`}>
        <thead>
          <tr>
            <th scope="col">{COUPON_TEXTS.item}</th>
            <th scope="col" className={table.number}>
              {COUPON_TEXTS.quantity}
            </th>
            <th scope="col" className={table.number}>
              {COUPON_TEXTS.unitPrice}
            </th>
            <th scope="col" className={table.number}>
              {COUPON_TEXTS.total}
            </th>
          </tr>
        </thead>
        <tbody>
          {items.map((item, position) => (
            // oxlint-disable-next-line react/no-array-index-key -- the position is the identity of a line
            <tr key={position}>
              <td className={table.words}>{item.description}</td>
              <td data-label={COUPON_TEXTS.quantity} className={table.number}>
                {formatQuantity(item.quantityE4)} {item.unit}
              </td>
              <td data-label={COUPON_TEXTS.unitPrice} className={table.number}>
                {formatCents(item.unitPriceCents)}
              </td>
              <td data-label={COUPON_TEXTS.total} className={table.number}>
                {formatCents(item.totalCents)}
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  )
}
