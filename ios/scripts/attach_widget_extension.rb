#!/usr/bin/env ruby
# frozen_string_literal: true

# Идемпотентное подключение расширения виджетов iOS (ScheduleWidgetExtension)
# к Xcode-проекту ios/Runner.xcodeproj с использованием гема xcodeproj (входит в CocoaPods).

require 'xcodeproj'

ios_dir = File.expand_path('..', __dir__)
repo_dir = File.expand_path('..', ios_dir)
project_path = File.join(ios_dir, 'Runner.xcodeproj')
pubspec_path = File.join(repo_dir, 'pubspec.yaml')

marketing_version = '1.4.0'
build_number = '5'
if File.exist?(pubspec_path)
  pubspec = File.read(pubspec_path)
  if (m = pubspec.match(/^version:\s*([0-9]+\.[0-9]+\.[0-9]+)(?:\+([0-9]+))?/))
    marketing_version = m[1]
    build_number = m[2] || '1'
  end
end

project = Xcodeproj::Project.open(project_path)
runner_target = project.targets.find { |t| t.name == 'Runner' }
abort('Target Runner not found in Runner.xcodeproj') unless runner_target

# Привязываем entitlements к Runner
runner_group = project.main_group.find_subpath('Runner', false)
if runner_group
  ent_ref = runner_group.files.find { |f| f.path == 'Runner.entitlements' } ||
            runner_group.new_file('Runner.entitlements')
  _ = ent_ref
  runner_target.build_configurations.each do |cfg|
    cfg.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'Runner/Runner.entitlements'
  end
end

ext_name = 'ScheduleWidgetExtension'
existing = project.targets.find { |t| t.name == ext_name }
if existing
  existing.build_configurations.each do |cfg|
    cfg.build_settings['MARKETING_VERSION'] = marketing_version
    cfg.build_settings['CURRENT_PROJECT_VERSION'] = build_number
  end
  project.save
  puts "#{ext_name} already attached (updated version #{marketing_version}+#{build_number})."
  exit 0
end

ext_target = project.new_target(
  :app_extension,
  ext_name,
  :ios,
  '15.0'
)

widget_group = project.main_group.find_subpath('ScheduleWidget', true)
widget_group.set_source_tree('<group>')
widget_group.set_path('ScheduleWidget')

swift_files = %w[
  SharedSnapshot.swift
  NextLessonWidget.swift
  LessonListWidgets.swift
  ScheduleWidgetBundle.swift
]

swift_files.each do |fname|
  ref = widget_group.files.find { |f| f.path == fname } || widget_group.new_file(fname)
  ext_target.source_build_phase.add_file_reference(ref, true)
end

%w[Info.plist ScheduleWidget.entitlements].each do |fname|
  widget_group.files.find { |f| f.path == fname } || widget_group.new_file(fname)
end

ext_target.add_system_framework('WidgetKit')
ext_target.add_system_framework('SwiftUI')

ext_target.build_configurations.each do |cfg|
  s = cfg.build_settings
  s['PRODUCT_NAME'] = ext_name
  s['PRODUCT_BUNDLE_IDENTIFIER'] = 'ru.nhtk.nhtkSchedule.ScheduleWidget'
  s['INFOPLIST_FILE'] = 'ScheduleWidget/Info.plist'
  s['GENERATE_INFOPLIST_FILE'] = 'NO'
  s['CODE_SIGN_ENTITLEMENTS'] = 'ScheduleWidget/ScheduleWidget.entitlements'
  s['CODE_SIGN_STYLE'] = 'Automatic'
  s['IPHONEOS_DEPLOYMENT_TARGET'] = '15.0'
  s['SWIFT_VERSION'] = '5.0'
  s['TARGETED_DEVICE_FAMILY'] = '1,2'
  s['SKIP_INSTALL'] = 'YES'
  s['LD_RUNPATH_SEARCH_PATHS'] = [
    '$(inherited)',
    '@executable_path/Frameworks',
    '@executable_path/../../Frameworks'
  ]
  s['MARKETING_VERSION'] = marketing_version
  s['CURRENT_PROJECT_VERSION'] = build_number
end

runner_target.add_dependency(ext_target)

embed_phase = runner_target.copy_files_build_phases.find { |p| p.name == 'Embed App Extensions' }
unless embed_phase
  embed_phase = runner_target.new_copy_files_build_phase('Embed App Extensions')
  embed_phase.symbol_dst_subfolder_spec = :plug_ins
end

build_file = embed_phase.add_file_reference(ext_target.product_reference, true)
build_file.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }

# Размещаем 'Embed App Extensions' сразу после 'Resources' (до '[CP] Embed Pods Frameworks'
# и 'Thin Binary'), а 'Thin Binary' оставляем последним шагом — это устраняет цикл
# сборки Xcode 15/16+ (ExtractAppIntentsMetadata ↔ Thin Binary).
# Важно: используем ObjectList#move (а не delete + Array#push), чтобы сохранить счётчик ссылок PBXObject!
phases = runner_target.build_phases
res_idx = phases.index(runner_target.resources_build_phase)
if res_idx && phases.include?(embed_phase)
  target_idx = phases.index(embed_phase) < res_idx ? res_idx : res_idx + 1
  phases.move(embed_phase, target_idx)
end

thin_phase = phases.find { |p| p.respond_to?(:name) && p.name == 'Thin Binary' }
if thin_phase && phases.include?(thin_phase)
  phases.move(thin_phase, phases.count - 1)
end

puts "Runner build phases order: #{phases.map(&:display_name).join(' -> ')}"
project.save
puts "Attached #{ext_name} (#{marketing_version}+#{build_number}) to Runner.xcodeproj"
