{ ... }:
{
  programs.awscli = {
    enable = true;

    settings = {
      "sso-session axr" = {
        sso_start_url = "https://axr.awsapps.com/start";
        sso_region = "us-west-2";
        sso_registration_scopes = "sso:account:access";
      };

      default = {
        sso_session = "axr";
        sso_account_id = "088966585880";
        sso_role_name = "AdministratorAccess";
        region = "us-east-1";
        output = "json";
      };

      # Member account for Baleh (infrastructure/00-global/organization.tf).
      "profile baleh" = {
        sso_session = "axr";
        sso_account_id = "509144673443";
        sso_role_name = "AdministratorAccess";
        region = "us-east-1";
        output = "json";
      };

      # Member account for netwx (infrastructure/00-global/organization.tf).
      "profile netwx" = {
        sso_session = "axr";
        sso_account_id = "935557959838";
        sso_role_name = "AdministratorAccess";
        region = "us-east-1";
        output = "json";
      };
    };
  };
}
