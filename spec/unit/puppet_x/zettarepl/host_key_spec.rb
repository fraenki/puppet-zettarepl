# frozen_string_literal: true

require 'spec_helper'
require 'puppet_x/zettarepl/host_key'

describe PuppetX::Zettarepl::HostKey do
  let(:config) { { 'type' => 'ssh', 'hostname' => 'backup.example.com' } }

  describe '.key_lines' do
    it 'returns sorted unique key lines without comments and markers' do
      output = <<~OUTPUT
        # Host backup.example.com found: line 1
        backup.example.com ssh-rsa AAAArsa
        |1|c2FsdA==|aGFzaA== ssh-ed25519 AAAAed25519 comment
        backup.example.com ssh-rsa AAAArsa
        @revoked backup.example.com ssh-ed25519 AAAArevoked
        incomplete
      OUTPUT
      expect(described_class.key_lines(output)).to eq("ssh-ed25519 AAAAed25519\nssh-rsa AAAArsa")
    end
  end

  describe '.known_hosts' do
    before(:each) do
      allow(File).to receive(:exist?).and_call_original
      allow(File).to receive(:exist?).with('/etc/ssh/ssh_known_hosts').and_return(true)
    end

    it 'searches the known hosts file for the host' do
      expect(described_class).to receive(:execute)
        .with(['/usr/bin/ssh-keygen', '-F', 'backup.example.com', '-f', '/etc/ssh/ssh_known_hosts'])
        .and_return("backup.example.com ssh-ed25519 AAAAed25519\n")
      expect(described_class.known_hosts('backup.example.com', 22)).to eq('ssh-ed25519 AAAAed25519')
    end

    it 'searches the known hosts file for the host and a non-default port' do
      expect(described_class).to receive(:execute)
        .with(['/usr/bin/ssh-keygen', '-F', '[backup.example.com]:2222', '-f', '/etc/ssh/ssh_known_hosts'])
        .and_return('')
      expect(described_class.known_hosts('backup.example.com', 2222)).to eq('')
    end

    it 'returns no keys if the known hosts file is missing' do
      allow(File).to receive(:exist?).with('/etc/ssh/ssh_known_hosts').and_return(false)
      expect(described_class).not_to receive(:execute)
      expect(described_class.known_hosts('backup.example.com', 22)).to eq('')
    end
  end

  describe '.keyscan' do
    it 'fetches the keys with ssh-keyscan and the timeout' do
      expect(described_class).to receive(:execute)
        .with(['/usr/bin/ssh-keyscan', '-q', '-T', '5', '-p', '2222', 'backup.example.com'])
        .and_return("[backup.example.com]:2222 ssh-ed25519 AAAAed25519\n")
      expect(described_class.keyscan('backup.example.com', 2222, 5)).to eq('ssh-ed25519 AAAAed25519')
    end
  end

  describe '.merge' do
    it 'uses the keys from the known hosts file' do
      allow(described_class).to receive(:known_hosts).with('backup.example.com', 22).and_return('ssh-ed25519 AAAAknown')
      expect(described_class).not_to receive(:keyscan)
      expect(described_class.merge(config, { 'host-key' => 'ssh-ed25519 AAAAold' })).to eq(config.merge('host-key' => 'ssh-ed25519 AAAAknown'))
    end

    it 'keeps the host key of the current definition' do
      allow(described_class).to receive(:known_hosts).and_return('')
      expect(described_class).not_to receive(:keyscan)
      expect(described_class.merge(config, { 'host-key' => 'ssh-ed25519 AAAAold' })).to eq(config.merge('host-key' => 'ssh-ed25519 AAAAold'))
    end

    it 'fetches the keys with the default timeout' do
      allow(described_class).to receive(:known_hosts).and_return('')
      expect(described_class).to receive(:keyscan).with('backup.example.com', 22, 10).and_return('ssh-ed25519 AAAAscan')
      expect(described_class.merge(config, nil)).to eq(config.merge('host-key' => 'ssh-ed25519 AAAAscan'))
    end

    it 'fetches the keys with the port and connect-timeout of the transport' do
      allow(described_class).to receive(:known_hosts).with('backup.example.com', 2222).and_return('')
      expect(described_class).to receive(:keyscan).with('backup.example.com', 2222, 3).and_return('ssh-ed25519 AAAAscan')
      described_class.merge(config.merge('port' => 2222, 'connect-timeout' => 3), nil)
    end

    it 'fails if no host key is found' do
      allow(described_class).to receive_messages(known_hosts: '', keyscan: '')
      expect { described_class.merge(config, nil) }.to raise_error(Puppet::Error, %r{Unable to find an SSH host key for backup.example.com port 22})
    end

    it 'fails without hostname' do
      expect { described_class.merge({ 'type' => 'ssh' }, nil) }.to raise_error(Puppet::Error, %r{requires hostname})
    end
  end
end
