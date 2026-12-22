#!/usr/bin/perl

use strict;
use FindBin;
use lib "$FindBin::Bin/../lib";
use File::Temp qw(tempdir);
use SUBF qw(read_file_raw write_file_raw subf_read subf_build);
use CEL;

chdir("$FindBin::Bin/../..") or die "Graphics build failed: $!\n";

my $source = "custom_tools/graphics";
my $original = "disc_image_original_extracted/SINArt";
my $patched = "disc_image_patched_extracted/SINArt";
my $work = tempdir("graphics_XXXXXXXX", TMPDIR => 1, CLEANUP => 1);

die "Graphics build failed: " . $patched . " is missing, run _01 first\n" if(!-d $patched);

print "\nBuilding graphics...\n\n";

my $total = 0;

my %only = map { $_ => 1 } @ARGV;

foreach my $folder (sort grep { -d $_ } glob($source . "/*"))
{
	(my $container = $folder) =~ s/.*\///;

	next if(%only && !$only{$container});
	my @images = sort glob($folder . "/*.png");

	next if(!@images);

	if($container eq "IMAG")
	{
		foreach my $image (@images)
		{
			(my $name = $image) =~ s/.*\///;
			$name =~ s/\.png$//;

			my $file = $original . "/" . $name . ".IMAG";

			die "Graphics build failed: " . $image . " has no " . $file . "\n" if(!-f $file);

			my $data = eval { imag_replace(read_file_raw($file), $image, $work) } or die "Graphics build failed: " . $@;

			write_file_raw($patched . "/" . $name . ".IMAG", $data);
			print "-> " . $name . ".IMAG\n";
			$total ++;
		}

		next;
	}

	if($container eq "CEL")
	{
		foreach my $image (@images)
		{
			(my $name = $image) =~ s/.*\///;
			$name =~ s/\.png$//;

			my $file = $original . "/" . $name;

			die "Graphics build failed: " . $image . " has no " . $file . "\n" if(!-f $file);

			my $data = eval { cel_replace(read_file_raw($file), $image, $work) } or die "Graphics build failed: " . $@;

			write_file_raw($patched . "/" . $name, $data);
			print "-> " . $name . "\n";
			$total ++;
		}

		next;
	}

	my $file = $original . "/" . $container . ".grf";

	die "Graphics build failed: " . $folder . " has no " . $file . "\n" if(!-f $file);

	my $members = subf_read(read_file_raw($file));
	my $count = 0;

	if(-f $folder . "/new_members.txt")
	{
		open(my $handle, '<', $folder . "/new_members.txt") or die "Graphics build failed: cannot read " . $folder . "/new_members.txt: $!\n";

		while(my $line = <$handle>)
		{
			next if($line !~ /^(\d+)\s+(\S+)\s+(\d+)\s*$/);

			my ($index, $name, $template) = ($1 + 0, $2, $3 + 0);

			die "Graphics build failed: new member " . $index . " of " . $container . ".grf must follow the last one\n" if($index != scalar(@{$members}));
			die "Graphics build failed: " . $container . ".grf has no template member " . $template . "\n" if(!$members->[$template]);

			push(@{$members}, { %{$members->[$template]}, 'Name' => $name, 'NameField' => pack("a16", $name) });
		}

		close($handle);
	}

	foreach my $image (@images)
	{
		(my $name = $image) =~ s/.*\///;

		die "Graphics build failed: " . $image . " is not named <member>_<frame>_<name>.png\n" if($name !~ /^(\d+)_(\d+)_/);

		my ($index, $frame) = ($1 + 0, $2 + 0);
		my $member = $members->[$index] or die "Graphics build failed: " . $container . ".grf has no member " . $index . " for " . $image . "\n";
		my $format = cel_format($member->{'Data'}, $frame);
		my $picture = image_read($image);
		my $resize = $picture->getwidth() != $format->{'Width'} || $picture->getheight() != $format->{'Height'};

		die "Graphics build failed: " . $image . " changes the size of a cel with more than one frame\n" if($resize && scalar(@{cel_frames(chunks_read($member->{'Data'}))}) != 1);

		(my $override = $image) =~ s/\.png$/.plut/;
		my $plut = -f $override ? plut_read($override) : undef;

		die "Graphics build failed: " . $override . " cannot be used with " . $image . ", which changes the cel size\n" if($plut && $resize);

		$member->{'Data'} = eval { $resize ? cel_create($member->{'Data'}, $image, $work) : cel_replace($member->{'Data'}, $image, $work, $frame, $plut) } or die "Graphics build failed: " . $container . ".grf member " . $index . " (" . $member->{'Name'} . ") frame " . $frame . ": " . $@;
		$count ++;
	}

	write_file_raw($patched . "/" . $container . ".grf", subf_build($members));
	printf("-> %s.grf, %d frames\n", $container, $count);
	$total += $count;
}

print "\nGraphics complete! " . $total . " images inserted.\n";

sub plut_read
{
	my $file = $_[0];

	my %entries;

	open(my $handle, '<', $file) or die "Graphics build failed: cannot read " . $file . ": $!\n";

	while(my $line = <$handle>)
	{
		next if($line =~ /^\s*$/);

		die "Graphics build failed: " . $file . " has a line that is not <entry> <RRGGBB>\n" if($line !~ /^\s*(\d+)\s+([0-9A-Fa-f]{6})\s*$/);

		my ($slot, $hex) = ($1 + 0, $2);
		my ($r, $g, $b) = map { hex($_) >> 3 } unpack("(A2)3", $hex);

		$entries{$slot} = ($r << 10) | ($g << 5) | $b;
	}

	close($handle);

	return \%entries;
}
