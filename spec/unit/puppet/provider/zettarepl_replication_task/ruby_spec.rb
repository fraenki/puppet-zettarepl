# frozen_string_literal: true

require 'spec_helper'
require 'tmpdir'
require 'puppet_x/zettarepl/config_file'
require 'puppet_x/zettarepl/host_key'

describe Puppet::Type.type(:zettarepl_replication_task).provider(:ruby) do
  let(:type_class) { Puppet::Type.type(:zettarepl_replication_task) }
  let(:config_file) { PuppetX::Zettarepl::ConfigFile }
  let(:entry) { { 'type' => 'local' } }

  before(:each) do
    allow(config_file).to receive(:read).and_return('replication-tasks' => { 'example' => entry })
  end

  it 'manages the replication-tasks section' do
    expect(described_class.section).to eq('replication-tasks')
  end

  it 'returns one provider per entry' do
    instances = described_class.instances
    expect(instances.map(&:name)).to eq(['example'])
    expect(instances.first.config).to eq(entry)
  end

  it 'writes a new entry to its section' do
    resource = type_class.new(name: 'other', config: entry)
    expect(config_file).to receive(:write).with({ 'replication-tasks' => { 'example' => entry, 'other' => entry } })
    resource.provider.create
  end

  describe 'with private_key_file and host_key_lookup' do
    let(:tmpdir) { Dir.mktmpdir }
    let(:path) { File.join(tmpdir, 'id_ed25519') }
    let(:transport) { { 'type' => 'ssh', 'hostname' => 'backup.example.com' } }
    let(:config) { { 'direction' => 'push', 'transport' => transport } }
    let(:key) { { 'private-key' => "key\n" } }

    before(:each) do
      File.write(path, "key\n")
    end

    after(:each) do
      FileUtils.remove_entry(tmpdir)
    end

    it 'writes the content of the file as private-key of the transport on create' do
      resource = type_class.new(name: 'other', config: config, private_key_file: path)
      expect(config_file).to receive(:write).with({ 'replication-tasks' => { 'example' => entry, 'other' => config.merge('transport' => transport.merge(key)) } })
      resource.provider.create
    end

    it 'writes the looked up host key to the transport on create' do
      resource = type_class.new(name: 'other', config: config, host_key_lookup: true)
      expect(PuppetX::Zettarepl::HostKey).to receive(:merge).with(transport, nil).and_return(transport.merge('host-key' => 'ssh-ed25519 AAAA'))
      expect(config_file).to receive(:write).with({ 'replication-tasks' => { 'example' => entry, 'other' => config.merge('transport' => transport.merge('host-key' => 'ssh-ed25519 AAAA')) } })
      resource.provider.create
    end

    it 'passes the current transport to the host key lookup on change' do
      current = config.merge('transport' => transport.merge('host-key' => 'ssh-ed25519 AAAAold'))
      resource = type_class.new(name: 'example', config: config, host_key_lookup: true, private_key_file: path)
      resource.provider.instance_variable_set(:@property_hash, { ensure: :present, config: current })
      expect(PuppetX::Zettarepl::HostKey).to receive(:merge).with(transport.merge(key), current['transport']).and_return(transport.merge(key).merge('host-key' => 'ssh-ed25519 AAAAold'))
      expect(config_file).to receive(:write).with({ 'replication-tasks' => { 'example' => config.merge('transport' => transport.merge(key).merge('host-key' => 'ssh-ed25519 AAAAold')) } })
      resource.provider.config = config
    end

    it 'fails without a transport hash in config' do
      resource = type_class.new(name: 'other', config: { 'direction' => 'push' }, host_key_lookup: true)
      expect { resource.provider.create }.to raise_error(Puppet::Error, %r{require a transport hash})
    end

    it 'leaves the config unchanged without both parameters' do
      resource = type_class.new(name: 'other', config: config)
      expect(resource.provider.entry_config(config)).to eq(config)
    end
  end
end
