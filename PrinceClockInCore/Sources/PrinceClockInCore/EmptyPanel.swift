/// What the panel says in place of tiles while no login is tracked and there is no setup list,
/// above Add Logins….
public enum EmptyPanel {
    /// Shown from the moment no login is tracked, before discovery answers.
    public static let title = "No Logins Yet"

    /// Under the title once discovery found nothing in the config files: how to get a login.
    public static let nothingFoundMessage =
        "No AWS SSO sessions, Databricks profiles, gcloud accounts or Azure CLI tenants in your config "
        + "files. Log in once with the aws, databricks, gcloud or az CLI, or add your own command."
}
