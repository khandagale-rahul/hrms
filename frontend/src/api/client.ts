/** Validation messages per field, as the API returns them on 422. */
export type FieldErrors = Record<string, string[]>;

export class ApiError extends Error {
  readonly status: number;
  readonly fieldErrors: FieldErrors;

  constructor(status: number, fieldErrors: FieldErrors = {}) {
    super(`Request failed with status ${status}`);
    this.name = "ApiError";
    this.status = status;
    this.fieldErrors = fieldErrors;
  }
}

type ApiRequestInit = Omit<RequestInit, "body"> & { json?: unknown };

/**
 * Calls the Rails API on the same origin. The session cookie is sent
 * automatically (same-origin); non-2xx responses throw an ApiError.
 */
export async function apiFetch<T>(
  path: string,
  { json, headers, ...init }: ApiRequestInit = {},
): Promise<T> {
  const requestHeaders = new Headers(headers);
  requestHeaders.set("Accept", "application/json");
  if (json !== undefined) {
    requestHeaders.set("Content-Type", "application/json");
  }

  // An absolute URL: the browser would resolve a relative one itself,
  // but Node's fetch in tests needs a base.
  const response = await fetch(new URL(`/api${path}`, window.location.origin), {
    ...init,
    headers: requestHeaders,
    body: json === undefined ? undefined : JSON.stringify(json),
  });

  if (!response.ok) {
    throw new ApiError(response.status, await readFieldErrors(response));
  }

  return (await response.json()) as T;
}

async function readFieldErrors(response: Response): Promise<FieldErrors> {
  try {
    const body: unknown = await response.json();
    if (hasFieldErrors(body)) return body.errors;
  } catch {
    // Not JSON (e.g. a proxy error page): there are no field errors to show.
  }
  return {};
}

function hasFieldErrors(body: unknown): body is { errors: FieldErrors } {
  return (
    typeof body === "object" &&
    body !== null &&
    "errors" in body &&
    typeof body.errors === "object" &&
    body.errors !== null
  );
}
