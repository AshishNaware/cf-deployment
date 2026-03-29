#!/usr/bin/env ruby
# Ensures vm_type "diego-cell-gpu" (g4dn.xlarge) exists in a BOSH cloud config YAML file.
# Omits ephemeral_disk on the vm_type so cf-deployment's 100GB_ephemeral_disk vm_extension
# is the single source of truth. root_disk.size is in MiB (bosh-aws-cpi); 51200 = 50 GiB.
#
# Usage (from anywhere):
#   bosh -e "$BOSH_ENVIRONMENT" cloud-config > cc.yml
#   ruby /path/to/cf-deployment/iaas-support/aws/merge-diego-cell-gpu-vm-type.rb cc.yml
#   bosh -e "$BOSH_ENVIRONMENT" update-cloud-config cc.yml
#
# Creates cc.yml.bak before modifying. Re-run to refresh an existing diego-cell-gpu entry.

require "yaml"
require "fileutils"

path = ARGV[0] or abort "usage: #{$PROGRAM_NAME} <cc.yml>"

unless File.file?(path)
  abort "file not found: #{path}"
end

cc = YAML.load_file(path)
unless cc.is_a?(Hash)
  abort "expected cloud config hash at top level"
end

entry = {
  "name" => "diego-cell-gpu",
  "cloud_properties" => {
    "instance_type" => "g4dn.xlarge",
    "root_disk" => { "size" => 51_200, "type" => "gp3" },
  },
}

cc["vm_types"] ||= []
idx = cc["vm_types"].index { |v| v.is_a?(Hash) && v["name"] == "diego-cell-gpu" }

FileUtils.cp(path, "#{path}.bak")

if idx
  cc["vm_types"][idx] = entry
  puts "Replaced existing vm_type diego-cell-gpu in #{path} (backup: #{path}.bak)"
else
  cc["vm_types"] << entry
  puts "Appended vm_type diego-cell-gpu to #{path} (backup: #{path}.bak)"
end

File.write(path, YAML.dump(cc))
puts "Run: bosh update-cloud-config #{path}"
