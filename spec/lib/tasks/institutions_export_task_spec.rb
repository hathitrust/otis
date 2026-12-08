# frozen_string_literal: true

require "rake"

EXPECTED_INSTITUTIONS_COUNT = 7 # includes social and private
EXPECTED_SAML_ENTITIES_COUNT = 5 # just the enabled=1 ones

module Otis
  RSpec.describe "otis:institutions_export" do
    before(:all) do
      Rails.application.load_tasks
    end

    before(:each) do
      HTInstitution.delete_all
      remove_generated_files
      5.times do
        create(:ht_institution, enabled: 1) # Enabled for login
      end
      create(:ht_institution, enabled: 0) # Disabled
      create(:ht_institution, enabled: 2) # Private
      create(:ht_institution, enabled: 3) # Social login
    end

    after(:each) do
      remove_generated_files
    end

    def remove_generated_files
      if File.exist? ht_institutions_file
        FileUtils.rm ht_institutions_file
      end
      if File.exist? ht_saml_entity_ids_file
        FileUtils.rm ht_saml_entity_ids_file
      end
    end

    def ht_institutions_file
      File.join(Otis.config.export_files_directory, Otis.config.ht_institutions_file)
    end

    def ht_saml_entity_ids_file
      File.join(Otis.config.export_files_directory, Otis.config.ht_saml_entity_ids_file)
    end

    it "writes the expected files" do
      Rake::Task["otis:institutions_export"].invoke
      expect(File).to exist(ht_institutions_file)
      expect(File).to exist(ht_saml_entity_ids_file)
      ht_institutions_file_content = File.readlines(ht_institutions_file, chomp: true)
      header = ht_institutions_file_content.shift
      expect(header).to match(/^inst_id\tname\tGenerated on \d{4}-\d{2}-\d{2}$/)
      ht_saml_entity_ids_file_content = File.readlines(ht_saml_entity_ids_file, chomp: true)
      HTInstitution.where(enabled: 1).each do |inst|
        expect(ht_institutions_file_content).to include [inst.inst_id, inst.name].join("\t")
        expect(ht_saml_entity_ids_file_content).to include [inst.entityID, inst.name].join("\t")
      end
      expect(ht_institutions_file_content.count).to equal EXPECTED_INSTITUTIONS_COUNT
      expect(ht_saml_entity_ids_file_content.count).to equal EXPECTED_SAML_ENTITIES_COUNT
    end
  end
end
