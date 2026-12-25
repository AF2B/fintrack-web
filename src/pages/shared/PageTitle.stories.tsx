import type { Meta, StoryObj } from '@storybook/react-vite'

import { PageTitle } from './PageTitle'

const meta = { component: PageTitle, args: { children: 'Planilha' } } satisfies Meta<
  typeof PageTitle
>

export default meta

type Story = StoryObj<typeof meta>

export const Alone: Story = {}

export const WithActions: Story = {
  args: { actions: <button type="button">Novo lançamento</button> },
}
