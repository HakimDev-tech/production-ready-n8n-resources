# Error classification matrix

| Class | Typical signal | Retry by default? | Required decision |
|---|---|---:|---|
| Transient | Temporary network interruption or documented retryable response | Sometimes | Confirm provider semantics; cap attempts and elapsed time |
| Permanent | Invalid request, missing required field, authorization failure | No | Correct configuration or input |
| Ambiguous outcome | Timeout or connection loss after request may have reached destination | No blind retry | Reconcile destination state or use idempotency key |
| Data-quality | Schema mismatch, invalid identifier, malformed content | No | Reject, quarantine, or request correction |
| Business-rule | Policy rejection, approval denied, threshold exceeded | No | Record decision and stop protected action |
| Capacity | Rate limit, queue backlog, exhausted quota | Conditional | Backpressure, defer, alert, and respect provider guidance |

A status code alone is not a complete classification. Interpret the provider's documented semantics and whether the request could have produced a side effect.
