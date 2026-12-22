#!/usr/bin/perl

use strict;
use FindBin;
use lib "$FindBin::Bin/../lib";
use Digest::SHA;
use File::Copy qw(copy);
use File::Find;
use File::Path qw(make_path remove_tree);
use JSON::PP qw(decode_json);
use SUBF qw(read_file_raw);

chdir("$FindBin::Bin/../..") or die "Build failed: $!\n";
$| = 1;

my $tool = $^O eq "MSWin32" ? "tools\\3dt.exe" : "tools/3dt";
my $discs = decode_json(read_file_raw("custom_tools/misc/discs.json"));
my %folders = ('original' => "disc_image_original_extracted", 'patched' => "disc_image_english_extracted");
my @steps = (
	[qw(misc/extract_text misc/extract_graphics)],
	[qw(text/subtitle_insert)],
	[qw(graphics/graphics_insert)],
	[qw(asm/asm_patch)],
	[qw(misc/iso_build)]
);

my $step = shift // "";

die "Choose a step from 1 to 5.\n" if($step !~ /^[1-5]$/);

extract() if($step == 1);
reset_files() if($step == 2);

foreach my $script (@{$steps[$step - 1]})
{
	system($^X, "custom_tools/" . $script . ".pl") == 0 or die "\n" . $script . " failed.\n";
}

compare() if($step == 5);

sub checksum
{
	my $file = $_[0];

	open(my $handle, '<:raw', $file) or die "Cannot read " . $file . ": $!\n";

	my $sha = Digest::SHA->new(256);

	$sha->addfile($handle);
	close($handle);

	return $sha->hexdigest;
}

sub extract
{
	opendir(my $folder, "discs") or die "Create a discs folder beside the BAT files and put both ISOs in it.\n";

	my %found;

	foreach my $file (sort grep { /\.iso$/i && -f "discs/" . $_ } readdir($folder))
	{
		my $size = -s "discs/" . $file;
		my @possible = grep { $discs->{$_}->{'size'} == $size } keys %{$discs};
		my $hash = @possible ? checksum("discs/" . $file) : "";
		my ($id) = grep { $discs->{$_}->{'sha256'} eq $hash } @possible;

		if(!defined($id))
		{
			print "Skipping " . $file . " (" . $size . " bytes, unrecognized image)\n";
			next;
		}

		die "Two copies of the " . $id . " ISO are in discs. Keep just one.\n" if($found{$id});

		print $file . " -> " . $id . "\n";
		$found{$id} = $file;
	}

	closedir($folder);

	my @missing = grep { !$found{$_} } sort keys %{$discs};

	die "Missing or wrong version: " . join(", ", @missing) . ". Check custom_tools/misc/discs.json.\n" if(@missing);

	foreach my $id (sort keys %found)
	{
		print "\nUnpacking the " . $id . " ISO...\n";
		remove_tree($folders{$id});
		system($tool, "unpack", "discs/" . $found{$id}, "-o", $folders{$id}) == 0 or die "Cannot unpack " . $found{$id} . "\n";
	}
}

sub reset_files
{
	my $from = $folders{'original'};
	my $to = "disc_image_patched_extracted";

	die "Run _01_extract_sources first.\n" if(!-f $from . "/launchme");

	print "Copying the Japanese files to " . $to . "...\n";
	remove_tree($to);

	find({ 'no_chdir' => 1, 'wanted' => sub {
		(my $target = $File::Find::name) =~ s/^\Q$from\E/$to/ or die "Unexpected file " . $File::Find::name . "\n";

		if(-d $_)
		{
			make_path($target);
		}
		else
		{
			copy($_, $target) or die "Cannot copy " . $_ . " to " . $target . ": $!\n";
		}
	}}, $from);
}

sub compare
{
	my ($image) = glob("build/*.iso");
	my $hash = checksum($image);

	print "\nSHA-256 " . $hash . "\n";

	if($hash ne $discs->{'patched'}->{'sha256'})
	{
		print "The image differs from the English patch. This is expected if you made edits.\n";
		exit 1;
	}

	print "The image matches the English patch.\n";
}
