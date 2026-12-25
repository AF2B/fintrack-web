import { FILE_TEXTS } from '../../constants/files'
import { useDownload } from '../../hooks/useDownload'
import { Button } from './Button'
import { FailureNote } from './FailureNote'

/**
 * Button that saves a file, and says when it could not.
 *
 * @param props.path - address of the file in the gateway
 * @param props.name - name that the browser suggests
 */
export function DownloadButton({
  label,
  path,
  name,
}: {
  readonly label: string
  readonly path: string
  readonly name: string
}) {
  const download = useDownload(path, name)
  return (
    <>
      <Button disabled={download.isRunning} onClick={download.run}>
        {download.isRunning ? FILE_TEXTS.preparing : label}
      </Button>
      {download.failure !== undefined && <FailureNote failure={download.failure} />}
    </>
  )
}
