// Bound each outbound request, including response consumption. Never forward credentials to redirects.
export function upstream(fetcher: typeof fetch, url: string, init: RequestInit): Promise<Response> {
  return fetcher(url, { ...init, redirect: "error", signal: AbortSignal.timeout(8000) });
}
