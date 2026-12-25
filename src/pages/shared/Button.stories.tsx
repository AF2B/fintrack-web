import type { Meta, StoryObj } from '@storybook/react-vite'

import { Button } from './Button'

const meta = { component: Button, args: { children: 'Salvar' } } satisfies Meta<typeof Button>

export default meta

type Story = StoryObj<typeof meta>

export const Primary: Story = { args: { kind: 'primary' } }

export const Secondary: Story = {}

export const Danger: Story = { args: { kind: 'danger' } }

export const Quiet: Story = { args: { kind: 'quiet' } }

export const Disabled: Story = { args: { disabled: true } }
