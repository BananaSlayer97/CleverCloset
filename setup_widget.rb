require 'xcodeproj'

project_path = '/Users/liuya/SwiftProject/CleverCloset/CleverCloset.xcodeproj'
project = Xcodeproj::Project.open(project_path)

# 1. Create target
widget_target = project.new_target(:app_extension, 'CleverClosetWidget', :ios, '17.0')

# 2. Add files
widget_group = project.main_group.find_subpath('CleverClosetWidget', true)
widget_group.set_source_tree('<group>')

# Find main app target to get its build phases etc
app_target = project.targets.find { |t| t.name == 'CleverCloset' }

# Add files to group
widget_file = widget_group.new_file('CleverClosetWidget.swift')
intent_file = widget_group.new_file('AppIntent.swift')

# Add files to compile phase
widget_target.add_file_references([widget_file, intent_file])

# Try to find or create AppGroup entitlement for both
# Note: For production an actual .entitlements file needs to be shared, assuming one isn't setup perfectly via script right now, we will just add the target and user can configure capabilities.

project.save
puts 'Widget target added successfully.'
