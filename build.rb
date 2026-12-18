require 'yaml'
require 'open3'

data = YAML.load_file('versions.yaml')

Dir.mkdir("built") unless Dir.exist?("built")

manifest = { "compilers" => [] }
versions = data['versions']
versions.each do |version|
  `git clone -q --depth 1 -b #{version} https://github.com/mruby/mruby.git mruby-#{version}`
   Dir.chdir("mruby-#{version}") do
     `rake -j5`
     `cp build/host/bin/mrbc ../built/mrbc-#{version}`
     `cp LICENSE ../built/mrbc-#{version}-LICENSE`
     `cp LEGAL ../built/mrbc-#{version}-LEGAL`
   end
   Dir.chdir "built" do
      bin = "mrbc-#{version}"
      out, err, status = Open3.capture3 "./#{bin} -o - -"
      unless status.success?
        puts err
        raise "`#{bin}` exited with code #{status.exitstatus}"
      end

      rite = out[0, 8]
      raise "failed to retrieve rite version" unless rite =~ /^RITE\d{4}$/

      manifest["compilers"] << { "version" => version, "path" => bin, "rite" => rite }
   end
end

File.write "built/manifest.yaml", YAML.dump(manifest)
