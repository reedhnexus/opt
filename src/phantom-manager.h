#pragma once

namespace PhantomManager {
enum DownloadResult { Ready, Busy, WriteError, NetworkError, IntegrityError };
DownloadResult prepare();
bool removeDownloaded();
}
