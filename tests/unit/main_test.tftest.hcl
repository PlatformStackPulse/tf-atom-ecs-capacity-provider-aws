# Unit Tests for tf-atom-ecs-capacity-provider-aws
#
# These tests use a mock AWS provider — no real AWS calls are made.
# Run with:        terraform test -test-directory=tests/unit
# Run verbose:     terraform test -test-directory=tests/unit -verbose
#
# Assertions target plan-KNOWN values only (the tf-label id string and
# input pass-throughs). Computed attributes such as the capacity provider
# ARN are unknown under a mock provider and are therefore not asserted on.

mock_provider "aws" {}

variables {
  # tf-label identity
  namespace = "eg"
  stage     = "test"
  name      = "thing"

  # module-specific required input
  auto_scaling_group_arn = "arn:aws:autoscaling:us-east-1:123456789012:autoScalingGroup:uuid:autoScalingGroupName/eg-test-thing-asg"
}

# ---------------------------------------------------------------------------
# Test: module creates the capacity provider when enabled (default)
# ---------------------------------------------------------------------------
run "creates_when_enabled" {
  command = plan

  assert {
    condition     = length(aws_ecs_capacity_provider.this) == 1
    error_message = "Exactly one capacity provider should be created when enabled."
  }

  assert {
    condition     = output.name == "eg-test-thing"
    error_message = "Capacity provider name should equal the tf-label id 'eg-test-thing'."
  }

  assert {
    condition     = aws_ecs_capacity_provider.this[0].auto_scaling_group_provider[0].auto_scaling_group_arn == var.auto_scaling_group_arn
    error_message = "auto_scaling_group_arn input should pass through to the ASG provider block."
  }
}

# ---------------------------------------------------------------------------
# Test: managed scaling knobs pass through to the resource
# ---------------------------------------------------------------------------
run "managed_scaling_passthrough" {
  command = plan

  variables {
    target_capacity           = 75
    minimum_scaling_step_size = 2
    maximum_scaling_step_size = 20
  }

  assert {
    condition     = aws_ecs_capacity_provider.this[0].auto_scaling_group_provider[0].managed_scaling[0].status == "ENABLED"
    error_message = "Managed scaling should be ENABLED by default."
  }

  assert {
    condition     = aws_ecs_capacity_provider.this[0].auto_scaling_group_provider[0].managed_scaling[0].target_capacity == 75
    error_message = "target_capacity input should pass through to managed_scaling."
  }

  assert {
    condition     = aws_ecs_capacity_provider.this[0].auto_scaling_group_provider[0].managed_scaling[0].maximum_scaling_step_size == 20
    error_message = "maximum_scaling_step_size input should pass through to managed_scaling."
  }
}

# ---------------------------------------------------------------------------
# Test: module creates nothing when disabled
# ---------------------------------------------------------------------------
run "disabled_creates_nothing" {
  command = plan

  variables {
    enabled = false
  }

  assert {
    condition     = length(aws_ecs_capacity_provider.this) == 0
    error_message = "No capacity provider should be created when enabled = false."
  }

  assert {
    condition     = output.arn == null
    error_message = "arn output should be null when the module is disabled."
  }

  assert {
    condition     = output.name == null
    error_message = "name output should be null when the module is disabled."
  }
}
