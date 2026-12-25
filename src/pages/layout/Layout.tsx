import { Link, Outlet } from '@tanstack/react-router'

import { BRAND } from '../../constants/brand'
import { LAYOUT_TEXTS, MENU, SIGN_OUT_ADDRESS } from '../../constants/layout'
import { PATHS } from '../../constants/paths'
import { usePageTitle } from '../../hooks/usePageTitle'
import { useSession } from '../../hooks/useSession'
import styles from './Layout.module.css'

/** Frame around every page: the brand, the menu and who is signed in. */
export function Layout() {
  usePageTitle()
  return (
    <>
      <header className={styles.header}>
        <Link to={PATHS.home} className={styles.brand}>
          {BRAND.name}
          <span className={styles.mark}>{BRAND.mark}</span>
        </Link>
        <nav aria-label={LAYOUT_TEXTS.navigation} className={styles.menu}>
          {MENU.map(({ path, label }) => (
            <Link key={path} to={path} className={styles.item} activeOptions={{ exact: true }}>
              {label}
            </Link>
          ))}
        </nav>
        <Person />
      </header>
      <main className={styles.main}>
        <Outlet />
      </main>
    </>
  )
}

/** Shows nothing in an installation without a login. */
function Person() {
  const session = useSession()
  if (session.status !== 'success' || session.data.email === '') {
    return null
  }
  return (
    <div className={styles.person}>
      <span>{session.data.email}</span>
      {session.data.shared && <span>{LAYOUT_TEXTS.family}</span>}
      <a href={SIGN_OUT_ADDRESS}>{LAYOUT_TEXTS.signOut}</a>
    </div>
  )
}
