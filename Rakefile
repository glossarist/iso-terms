# frozen_string_literal: true

require "bundler/setup"
require_relative "lib/iso_terms"

task default: %i[catalog fetch build]

desc "Download ISO Open Data catalog"
task :catalog do
  pipeline = IsoTerms::Pipeline.new(root_dir: Dir.pwd)
  pipeline.refresh
end

desc "Fetch STS XML from ISO OBP (skips cached)"
task :fetch do
  pipeline = IsoTerms::Pipeline.new(root_dir: Dir.pwd)
  pipeline.refresh
  pipeline.fetch
end

desc "Build Glossarist dataset from cached STS XML"
task :build do
  pipeline = IsoTerms::Pipeline.new(root_dir: Dir.pwd)
  pipeline.build
end

desc "Show pipeline status"
task :status do
  pipeline = IsoTerms::Pipeline.new(root_dir: Dir.pwd)
  pipeline.status
end

desc "Delete dataset (keeps cache)"
task :clean do
  FileUtils.rm_rf("dataset")
  puts "Cleaned dataset/"
end

desc "Delete cache and dataset (forces re-fetch)"
task :reset do
  FileUtils.rm_rf("cache")
  FileUtils.rm_rf("dataset")
  puts "Reset cache/ and dataset/"
end

desc "Delete everything including catalog"
task :clobber do
  FileUtils.rm_rf("catalog")
  FileUtils.rm_rf("cache")
  FileUtils.rm_rf("dataset")
  puts "Clobbered catalog/, cache/, and dataset/"
end
