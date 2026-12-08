# Mitigations

## SSRF / IMDS
- Enforce **IMDSv2**: `aws ec2 modify-instance-metadata-options --http-tokens required --http-put-response-hop-limit 1`.
- Block egress to `169.254.169.254` from workloads that don't need metadata.
- App-side: strict allowlist (scheme + host), resolve DNS and reject link-local/private ranges, disable redirects to internal, no raw fetch of user URLs.

## IAM least privilege
- Replace `s3:*`/`*` with exact actions and bucket ARNs (`arn:aws:s3:::bucket`, `arn:aws:s3:::bucket/*`).
- Separate read/write roles; permission boundaries; regular Access Analyzer.

## S3 public access
- Enable S3 Block Public Access (account + bucket).
- No `AllUsers`/`AuthenticatedUsers` grants; bucket-owner-enforced ownership.
- Detect with CloudTrail + Config rule `s3-bucket-public-read-prohibited`.

## Detection & response
- Sigma rule for metadata URL in web logs; GuardDuty `UnauthorizedAccess:IAMUser/InstanceCredentialExfiltration`.
- On suspected cred theft: revoke role sessions (attach deny-all inline policy), rotate, review CloudTrail for the role.
