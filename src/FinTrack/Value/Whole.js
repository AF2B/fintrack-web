export const toNumber = (whole) => Number(whole)

export const wholeFrom = (number) => (Number.isSafeInteger(number) ? BigInt(number) : null)
