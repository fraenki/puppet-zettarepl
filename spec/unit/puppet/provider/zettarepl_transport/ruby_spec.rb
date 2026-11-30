# frozen_string_literal: true

require 'spec_helper'
require 'tmpdir'
require 'puppet_x/zettarepl/config_file'

describe Puppet::Type.type(:zettarepl_transport).provider(:ruby) do
  let(:type_class) { Puppet::Type.type(:zettarepl_transport) }
  let(:config_file) { PuppetX::Zettarepl::ConfigFile }
  let(:entry) { { 'type' => 'local' } }

  before(:each) do
    allow(config_file).to receive(:read).and_return('transports' => { 'example' => entry })
  end

  it 'manages the transports section' do
    expect(described_class.section).to eq('transports')
  end

  it 'returns one provider per entry' do
    instances = described_class.instances
    expect(instances.map(&:name)).to eq(['example'])
    expect(instances.first.config).to eq(entry)
  end

  it 'writes a new entry to its section' do
    resource = type_class.new(name: 'other', config: entry)
    expect(config_file).to receive(:write).with({ 'transports' => { 'example' => entry, 'other' => entry } })
    resource.provider.create
  end

  describe 'with private_key_file' do
    let(:tmpdir) { Dir.mktmpdir }
    let(:path) { File.join(tmpdir, 'id_ed25519') }
    let(:ssh) { { 'type' => 'ssh', 'hostname' => 'backup.example.com' } }

    before(:each) do
      File.write(path, "key\n")
    end

    after(:each) do
      FileUtils.remove_entry(tmpdir)
    end

    it 'writes the content of the file as private-key on create' do
      resource = type_class.new(name: 'other', config: ssh, private_key_file: path)
      expect(config_file).to receive(:write).with({ 'transports' => { 'example' => entry, 'other' => ssh.merge('private-key' => "key\n") } })
      resource.provider.create
    end

    it 'writes the content of the file as private-key on change' do
      resource = type_class.new(name: 'example', config: ssh, private_key_file: path)
      expect(config_file).to receive(:write).with({ 'transports' => { 'example' => ssh.merge('private-key' => "key\n") } })
      resource.provider.config = ssh
    end
  end

  describe 'with host_key_lookup' do
    let(:ssh) { { 'type' => 'ssh', 'hostname' => 'backup.example.com' } }
    let(:with_key) { ssh.merge('host-key' => 'ssh-ed25519 AAAA') }

    it 'writes the looked up host key on create' do
      resource = type_class.new(name: 'other', config: ssh, host_key_lookup: true)
      expect(PuppetX::Zettarepl::HostKey).to receive(:merge).with(ssh, nil).and_return(with_key)
      expect(config_file).to receive(:write).with({ 'transports' => { 'example' => entry, 'other' => with_key } })
      resource.provider.create
    end

    it 'passes the current definition to the lookup on change' do
      resource = type_class.new(name: 'example', config: ssh, host_key_lookup: true)
      resource.provider.instance_variable_set(:@property_hash, { ensure: :present, config: entry })
      expect(PuppetX::Zettarepl::HostKey).to receive(:merge).with(ssh, entry).and_return(with_key)
      expect(config_file).to receive(:write).with({ 'transports' => { 'example' => with_key } })
      resource.provider.config = ssh
    end
  end
end
