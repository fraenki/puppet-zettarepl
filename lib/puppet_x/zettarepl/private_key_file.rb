# frozen_string_literal: true

require_relative '../zettarepl'

# Reads local private key files for zettarepl transports.
module PuppetX::Zettarepl::PrivateKeyFile
  # Returns the transport definition with `private-key` set to the content of
  # the given file.
  #
  # @param config [Hash] the transport definition
  # @param path [String, nil] the absolute path of the private key file
  # @return [Hash] the transport definition, unchanged if path is nil
  # @raise [Puppet::Error] if the file cannot be read
  def self.merge(config, path)
    return config if path.nil?

    begin
      key = File.read(path)
    rescue SystemCallError => e
      raise Puppet::Error, "Unable to read private key file #{path}: #{e.message}"
    end
    config.merge('private-key' => key)
  end
end
