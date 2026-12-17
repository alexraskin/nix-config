{ pkgs, ... }:
let
  inherit (pkgs.pog) pog _;
  awsRegionFlag = _.flags.aws.region;

  aws_id = pog {
    name = "aws_id";
    description = "a quick and easy way to get your AWS account ID";
    flags = [ awsRegionFlag ];
    script = ''
      ${_.aws} sts get-caller-identity --query Account --output text --region "$region"
    '';
  };

  ecr_login = pog {
    name = "ecr_login";
    description = "a quick helper script to facilitate login to AWS ECR";
    flags = [ awsRegionFlag ];
    script = ''
      account=$(${_.aws} sts get-caller-identity --query Account --output text --region "$region")
      ${_.aws} ecr get-login-password --region "$region" |
        ${_.d} login --username AWS --password-stdin "$account.dkr.ecr.$region.amazonaws.com"
    '';
  };

  ecr_login_public = pog {
    name = "ecr_login_public";
    description = "a quick helper script to facilitate login to AWS public ECR";
    flags = [ awsRegionFlag ];
    script = ''
      ${_.aws} ecr-public get-login-password --region "$region" |
        ${_.d} login --username AWS --password-stdin public.ecr.aws
    '';
  };
in
{
  home.packages = [
    pkgs.ssm-session-manager-plugin
    aws_id
    ecr_login
    ecr_login_public
  ];

  home.shellAliases.ssm = "aws ssm start-session --target";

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
    };
  };
}
