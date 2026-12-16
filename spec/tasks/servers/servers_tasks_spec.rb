# frozen_string_literal: true

require 'rails_helper'
require 'rake'

RSpec.describe 'servers tasks', type: :task do
  let(:servers_yml_path) { './spec/fixtures/files/servers.yml' }

  before do
    Rails.application.load_tasks
  end

  after do
    Rake::Task.clear
  end

  describe 'servers task' do
    let(:task) { Rake::Task['servers'] }
    let!(:server) { create(:server) }

    it 'prints an API Mate link for each server when API_MATE_URL is set' do
      allow(Rails.configuration.x).to receive(:api_mate_url).and_return('https://api-mate.example.com/')

      expect { task.invoke }.to output(
        /\tapi_mate: #{Regexp.escape("https://api-mate.example.com/#server=#{server.url}&secret=#{server.secret}")}\n/
      ).to_stdout
    end

    it 'does not expose the server and secret in the API Mate query string' do
      allow(Rails.configuration.x).to receive(:api_mate_url).and_return('https://api-mate.example.com/')

      expect { task.invoke }.not_to output(/api_mate: [^#\n]*(server|secret)=/).to_stdout
    end

    it 'prints when the server state last changed' do
      expect { task.invoke }.to output(/\tstate changed at: #{Regexp.escape(server.state_changed_at)}\n/).to_stdout
    end

    it 'does not print an API Mate link when API_MATE_URL is not set' do
      allow(Rails.configuration.x).to receive(:api_mate_url).and_return(nil)

      expect { task.invoke }.not_to output(/api_mate/).to_stdout
    end
  end

  describe 'servers:addAll task' do
    let(:task) { Rake::Task['servers:addAll'] }
    let(:servers_yml_path) { './spec/fixtures/files/servers.yml' }

    it 'adds all servers from yml file' do
      expect {
        task.invoke(servers_yml_path)
      }.to change { Server.all.size }.by(3)
    end
  end

  describe 'servers:sync task' do
    let(:task) { Rake::Task['servers:sync'] }
    let(:servers_yml_path) { './spec/fixtures/files/servers.yml' }
    let(:mode) { 'cordon' }
    let(:dryrun) { false }

    it 'calls ServerSync.sync_file with correct arguments' do
      expect(ServerSync).to receive(:sync_file).with(servers_yml_path, mode, dryrun)
      task.invoke(servers_yml_path, mode, dryrun)
    end
  end

  describe 'servers:yaml task' do
    let(:task) { Rake::Task['servers:yaml'] }
    let(:verbose) { false }

    it 'calls ServerSync.dump with correct argument' do
      expect(ServerSync).to receive(:dump).with(verbose)
      task.invoke(verbose)
    end

    it 'outputs yaml data to stdout' do
      allow(ServerSync).to receive(:dump).with(verbose).and_return([{ url: 'https://example.com', secret: 'secret' }])
      expect { task.invoke(verbose) }.to output(%r{url: https://example.com}).to_stdout
    end
  end

  describe 'servers:update task' do
    let(:task) { Rake::Task['servers:update'] }

    it 'updates the tag when the fourth argument is non-empty' do
      server = create(:server, tag: nil, load_multiplier: 1.0)
      task.invoke(server.id, server.secret, '1.0', 'test-tag')
      expect(Server.find(server.id).tag).to eq('test-tag')
    end

    it 'clears the tag when the fourth argument is an empty string' do
      server = create(:server, tag: 'test-tag', load_multiplier: 1.0)
      task.invoke(server.id, server.secret, '1.0', '')
      expect(Server.find(server.id).tag).to be_nil
    end

    it 'keeps the existing tag when the fourth argument is omitted' do
      server = create(:server, tag: 'test-tag', load_multiplier: 1.0)
      task.invoke(server.id, server.secret, '1.0')
      expect(Server.find(server.id).tag).to eq('test-tag')
    end
  end
end
