/** Texts of the fiscal coupons. */
export const COUPON_TEXTS = {
  title: 'Cupom fiscal',
  note: 'Leia o QR code do cupom para guardar cada item da compra e acompanhar os preços.',
  openCamera: 'Abrir câmera',
  closeCamera: 'Fechar câmera',
  camera: 'Imagem da câmera',
  aim: 'Aponte para o QR code do cupom.',
  cameraFailed: 'A câmera não abriu. Permita o uso dela no navegador, ou cole o link.',
  noCamera:
    'Este navegador não lê QR code. Use a câmera do celular, copie o link que ela mostra e cole aqui.',
  read: 'Ler link',
  reading: 'Lendo…',
  openLink: 'Abrir o link em outra aba',
  fileNote: 'Ou envie a página do cupom salva no computador (HTML), ou o XML da nota.',
  of: (store: string) => `Cupom de ${store}`,
  summary: (date: string, total: string) => `${date} · ${total}`,
  recorded: (description: string, date: string) =>
    `Este cupom já está em “${description}”, de ${date}.`,
  similarNote: 'Achamos um gasto igual na planilha. Os itens vão para ele, sem contar duas vezes.',
  newEntry: 'Criar um novo',
  entryOption: (description: string, date: string, account: string) =>
    [description, date, account].filter((part) => part !== '').join(' · '),
  itemsLeft: 'O gasto já está na planilha. Faltam só os itens: tente de novo.',
  save: 'Guardar cupom',
  items: (count: number) => `Ver ${count === 1 ? 'o item' : `os ${count} itens`}`,
  view: 'Ver itens',
  viewOf: (description: string) => `Ver itens de ${description}`,
  item: 'Item',
  quantity: 'Quantidade',
  unitPrice: 'Preço',
  total: 'Total',
  remove: 'Remover cupom',
  removeQuestion:
    'Remover os itens deste lançamento? O valor continua na planilha. Não dá para desfazer.',
} as const

/** Longest link that a person can paste. */
export const COUPON_LIMITS = { link: 2000 } as const
