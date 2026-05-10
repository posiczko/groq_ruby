namespace :types do
  desc "Validate RBS syntax in sig/ (catches sigs that reference nonexistent types)"
  task :validate do
    sh "bundle exec rbs " \
       "-r uri -r ipaddr -r stringio -r tempfile -r net-http -r openssl -r resolv -r zlib " \
       "-I sig validate"
  end
end

desc "Validate RBS sigs"
task types: ["types:validate"]
