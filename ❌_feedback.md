1. Observability and operational design largely missing:
   * No monitoring, alerting, SLO/error budget, and no failure scenario analysis, disaster recovery, or upgrade plans.
   * These are the core competency areas for an SRE role. Only "getting features to work" was demonstrated; the "how to operate stably long-term" aspect is absent.
2. Multi-tenant design is demo-depth only: RBAC is bound directly to individual user emails (rather than teams/groups),
   * which does not scale; network isolation only has one policy targeting a single service, with no overall default-deny posture;
   * ResourceQuota and other resource governance are missing.
3. Some requirements not covered: the internal/corporate VPN access requirement was essentially not addressed.
4. Security practice issue: real OIDC client secrets and test account passwords were committed to the repository in plaintext.
   * For a role that is infrastructure/security-sensitive, this is something we weight heavily. (The candidate is also advised to rotate the Auth0 credentials immediately.)
