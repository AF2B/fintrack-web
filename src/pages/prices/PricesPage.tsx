import { PRICE_TEXTS } from '../../constants/prices'
import { type Basket, usePrices } from '../../hooks/usePrices'
import { formatCents, formatChange } from '../../lib/format'
import { CouponButton } from '../coupon/CouponButton'
import { Figures } from '../shared/Figures'
import { Loaded } from '../shared/Loaded'
import { PageTitle } from '../shared/PageTitle'
import { Panel } from '../shared/Panel'
import table from '../shared/Table.module.css'
import { ProductTable } from './ProductTable'

/** How the prices of what the person buys change. */
export function PricesPage() {
  const prices = usePrices()
  return (
    <>
      <PageTitle actions={<CouponButton />}>{PRICE_TEXTS.title}</PageTitle>
      <Loaded remote={prices}>
        {({ basket, products }) =>
          products.length === 0 ? (
            <p className={table.empty}>{PRICE_TEXTS.empty}</p>
          ) : (
            <>
              <BasketPanel basket={basket} />
              <Panel title={PRICE_TEXTS.products}>
                <ProductTable products={products} />
              </Panel>
            </>
          )
        }
      </Loaded>
    </>
  )
}

function BasketPanel({ basket }: { readonly basket: Basket }) {
  if (basket.count === 0) {
    return <p className={table.empty}>{PRICE_TEXTS.noBasket}</p>
  }
  return (
    <Panel title={PRICE_TEXTS.basket}>
      <Figures
        label={PRICE_TEXTS.basket}
        figures={[
          { label: PRICE_TEXTS.change, value: formatChange(basket.changeBp) },
          { label: PRICE_TEXTS.before, value: formatCents(basket.beforeCents) },
          { label: PRICE_TEXTS.now, value: formatCents(basket.nowCents) },
        ]}
      />
      <p>{PRICE_TEXTS.explanation(basket.count)}</p>
    </Panel>
  )
}
