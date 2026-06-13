# Design a multi-tenant cluster for app developer teams

> [!IMPORTANT]  
> You’re welcome to use resources as you normally would, but please don’t rely on AI tools to do the work. 
> We’ll be discussing your approach and design decisions in depth in the interview, 
> so make sure you fully understand and can explain your technical decisions and the code.

The task is to design a Kubernetes cluster for multiple application development teams to deploy their services. 
The developer teams are independent of each other and are considered different tenants of the cluster.

Use open-source tools to accomplish the following:
## Requirements
- Namespaces should be used as a unit of tenancy.
- Teams are given kubectl access to the cluster, but only to their service’s namespace.
- Access model:
    - Assuming the existence of an OAuth / OIDC Identity Provider. For this exercise, you may use any OIDC provider of your choosing. GitHub and Okta developer/free trial are freely available for use.
    - AuthN:
        - Users should be able to access the cluster kubectl, authenticated via OIDC login.
    - AuthZ:
        - Developer teams should only have kubectl access to their own team’s namespace.
        - They should not have access to manage ***any*** cluster-scoped resources
        - They should not have access to manage ***select*** namespace-scoped resources (for this exercise, dev teams cannot create DaemonSets).
- Network security
    - Services in different namespaces should not be able to communicate with each other.
- Use Terraform where appropriate

## Other Improvements
- Noisy neighbor. Tenants may opt-in for their workloads to be unaffected by other tenants in the cluster.
    - How would you guarantee this?
- The cluster may also run internal services (not exposed to the Internet).
    - How would you make services available to the corporate network/VPN?