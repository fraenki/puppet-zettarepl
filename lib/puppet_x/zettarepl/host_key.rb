# frozen_string_literal: true

require 'puppet/util/execution'
require_relative '../zettarepl'

# Looks up the SSH host keys of the remote host of a zettarepl transport.
module PuppetX::Zettarepl::HostKey
  # @return [String] the system-wide known hosts file
  def self.known_hosts_file
    '/etc/ssh/ssh_known_hosts'
  end

  # Returns the transport definition with `host-key` set to the host keys of
  # the remote host. The keys are taken from the known hosts file, from the
  # current definition or, if neither has keys, fetched with ssh-keyscan
  # using the `connect-timeout` of the transport (default 10 seconds).
  #
  # @param config [Hash] the transport definition
  # @param current [Hash, nil] the transport definition in the definition file
  # @return [Hash] the transport definition with `host-key`
  # @raise [Puppet::Error] if config has no hostname or no host key is found
  def self.merge(config, current)
    hostname = config['hostname']
    raise Puppet::Error, 'host_key_lookup requires hostname in config' unless hostname.is_a?(String) && !hostname.empty?

    port = config.fetch('port', 22)
    keys = known_hosts(hostname, port)
    keys = current['host-key'].to_s if keys.empty? && current.is_a?(Hash)
    keys = keyscan(hostname, port, config.fetch('connect-timeout', 10)) if keys.empty?
    raise Puppet::Error, "Unable to find an SSH host key for #{hostname} port #{port}" if keys.empty?

    config.merge('host-key' => keys)
  end

  # Searches the known hosts file for the keys of the host.
  #
  # @param hostname [String] the remote host
  # @param port [Integer] the SSH port of the remote host
  # @return [String] the host keys, empty if none are found
  def self.known_hosts(hostname, port)
    return '' unless File.exist?(known_hosts_file)

    host = (port == 22) ? hostname : "[#{hostname}]:#{port}"
    key_lines(execute(['/usr/bin/ssh-keygen', '-F', host, '-f', known_hosts_file]))
  end

  # Fetches the keys of the host with ssh-keyscan.
  #
  # @param hostname [String] the remote host
  # @param port [Integer] the SSH port of the remote host
  # @param timeout [Integer] the connection timeout in seconds
  # @return [String] the host keys, empty if none are fetched
  def self.keyscan(hostname, port, timeout)
    key_lines(execute(['/usr/bin/ssh-keyscan', '-q', '-T', timeout.to_s, '-p', port.to_s, hostname]))
  end

  # Runs a command and returns its standard output, regardless of the exit
  # status.
  #
  # @param command [Array<String>] the command and its arguments
  # @return [String] the standard output
  def self.execute(command)
    Puppet::Util::Execution.execute(command, failonfail: false, combine: false).to_s
  end

  # Converts known hosts lines to sorted `<type> <base64>` lines. Comments and
  # lines with markers (`@cert-authority`, `@revoked`) are skipped.
  #
  # @param output [String] lines in known hosts format
  # @return [String] the host keys, one per line
  def self.key_lines(output)
    fields = output.lines.map(&:split).reject { |line| line.length < 3 || line[0].start_with?('#', '@') }
    fields.map { |line| line[1, 2].join(' ') }.uniq.sort.join("\n")
  end
end
