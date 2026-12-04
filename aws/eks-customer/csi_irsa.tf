# IRSA roles for the EBS and EFS CSI drivers.
#
# Both drivers are EKS managed addons (eks_addons.tf). Without a service
# account role they fall back to the node instance profile through IMDS, which
# forces the node role to carry volume and file system permissions. With these
# roles the controllers get their own web identity credentials and the node
# role no longer needs ec2:AttachVolume / DetachVolume / CreateVolume / ...

data "aws_partition" "current" {}

module "ebs_csi_irsa" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "5.44.0"

  role_name = "ebs-csi-${module.eks.cluster_name}"

  role_policy_arns = {
    AmazonEBSCSIDriverPolicy = "arn:${data.aws_partition.current.partition}:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
  }

  oidc_providers = {
    one = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["kube-system:ebs-csi-controller-sa"]
    }
  }
}

module "efs_csi_irsa" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "5.44.0"

  role_name = "efs-csi-${module.eks.cluster_name}"

  role_policy_arns = {
    AmazonEFSCSIDriverPolicy = "arn:${data.aws_partition.current.partition}:iam::aws:policy/service-role/AmazonEFSCSIDriverPolicy"
  }

  # The AWS EFS addon guide trusts kube-system:efs-csi-* because the node
  # daemonset can also run with the addon role; list both accounts explicitly.
  oidc_providers = {
    one = {
      provider_arn = module.eks.oidc_provider_arn
      namespace_service_accounts = [
        "kube-system:efs-csi-controller-sa",
        "kube-system:efs-csi-node-sa",
      ]
    }
  }
}
