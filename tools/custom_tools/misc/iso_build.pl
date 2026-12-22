#!/usr/bin/perl

use strict;
use FindBin;
use File::Copy;
use JSON::PP;

chdir("$FindBin::Bin/../..") or die "Build failed: $!\n";

my $windows = $^O eq "MSWin32";
my $three_dt = $windows ? "tools\\3dt.exe" : "tools/3dt";
my $title = "Crayon Shin-chan - Mystery of the Puzzle Demon King (English)";
my $tree = "disc_image_patched_extracted";
my $image = "build/" . $title . ".iso";
my $layout_file = $tree . "/layout.json";
my $block_size = 2048;
my $image_blocks = 164140;
my $free = [[141000, 163839]];
my %renames = ("SINArt/Game_Bg.IMAG" => "SINArt/Subtitles");
my $json = JSON::PP->new->canonical->pretty->indent_length(2)->space_before(0);

die "Build failed: " . $tree . " is missing, run _01 first\n" if(!-f $tree . "/launchme");

print "\nBuilding the English image...\n\n";

my $layout = $json->decode(read_file("custom_tools/misc/layout.json"));
my $label = $layout->{'disc_label'};
my @fixed = map { [$_, $_ + $label->{'root_directory_block_count'}] } @{$label->{'root_directory_avatar_list'}};
my $moved = 0;

push @fixed, [0, 2];

foreach my $tag (@{$layout->{'rom_tags'}})
{
	next if(!$tag->{'size'} || $tag->{'type'} == 12);

	die "Build failed: unsupported ROM tag type " . $tag->{'type'} . "\n" if($tag->{'type'} !~ /^(2|5|7|13|16)$/);

	my $start = $tag->{'offset'} + ($tag->{'type'} == 2 ? 0 : 1);
	my $blocks = $tag->{'type'} == 2 ? $tag->{'size'} : int(($tag->{'size'} + $block_size - 1) / $block_size);

	push @fixed, [$start, $start + $blocks];
}

my @occupied = @fixed;

foreach my $entry (@{$layout->{'entries'}})
{
	push @occupied, map { [$_, $_ + $entry->{'block_count'}] } @{$entry->{'avatar_list'}};
}

foreach my $range (@{$free})
{
	die "Build failed: declared free range is occupied or outside the volume\n" if($range->[0] < 2 || $range->[1] >= $label->{'volume_block_count'} || $range->[0] > $range->[1] || overlaps($range->[0], $range->[1] + 1, \@occupied));
}

foreach my $entry (@{$layout->{'entries'}})
{
	next if($entry->{'kind'} ne "file");

	if(exists($renames{$entry->{'path'}}) && -e $tree . "/" . $renames{$entry->{'path'}})
	{
		my $path = $renames{$entry->{'path'}};
		my @parts = split(/\//, $path);

		die "Build failed: both " . $entry->{'path'} . " and " . $path . " are in " . $tree . ", but they share one slot\n" if(-e $tree . "/" . $entry->{'host_path'});

		$entry->{'path'} = $entry->{'host_path'} = $path;
		$entry->{'filename'} = $parts[-1];
		$entry->{'filename_raw_hex'} = uc(unpack("H*", pack("a32", $parts[-1])));
		$entry->{'path_raw_hex'} = uc(unpack("H*", $path));
		$entry->{'path_components_raw_hex'} = [map { uc(unpack("H*", $_)) } @parts];
		$entry->{'type'} = 0;
		print "-> Directory entry " . $parts[-1] . " replaces the unused duplicate image in its slot\n";
	}

	my $file = $tree . "/" . $entry->{'host_path'};

	die "Build failed: " . $entry->{'path'} . " is missing from " . $tree . "\n" if(!-f $file);

	my $size = -s $file;
	my $blocks = int(($size + $block_size - 1) / $block_size);

	next if($blocks <= $entry->{'block_count'});
	die "Build failed: " . $entry->{'path'} . " grew to " . $size . " bytes, but its blocks are named by the disc's ROM tags or root directory and it cannot be moved\n" if(overlaps($entry->{'start_block'}, $entry->{'start_block'} + $entry->{'block_count'}, \@fixed));
	die "Build failed: " . $entry->{'path'} . " grew and is not a plain one-avatar file\n" if(!ordinary_file($entry));

	my ($range) = grep { $_->[1] - $_->[0] + 1 >= $blocks } @{$free};

	die "Build failed: no free range holds " . $entry->{'path'} . " at " . $blocks . " blocks\n" if(!defined($range));

	print "-> " . $entry->{'path'} . " " . $entry->{'byte_count'} . " -> " . $size . " bytes, moved to block " . $range->[0] . "\n";
	$entry->{'start_block'} = $range->[0];
	$entry->{'avatar_list'} = [$range->[0]];
	$entry->{'block_count'} = $blocks;
	$range->[0] += $blocks;
	$moved ++;
}

print "-> No files relocated.\n" if(!$moved);

(my $text = $json->encode($layout)) =~ s/\n/\r\n/g;
write_file($layout_file, $text);

mkdir("build");

my $packed = $image . ".tmp";

unlink($image, $packed);
print "\nPacking " . $image . "...\n\n";

if(system($three_dt, "pack", $tree, "-o", $packed, "--layout", $layout_file) != 0)
{
	my $code = $? >> 8;

	unlink($packed);
	die "Build failed: 3dt pack returned " . $code . "\n";
}

my $volume = -s $packed;

die "Build failed: 3dt wrote " . $volume . " bytes\n" if($volume % $block_size || $volume / $block_size > $image_blocks);

open(my $handle, '>>:raw', $packed) or die "Build failed: cannot extend " . $packed . ": $!\n";
print $handle "\x00" x ($image_blocks * $block_size - $volume);
close($handle) or die "Build failed: cannot extend " . $packed . ": $!\n";

print "\nVerifying " . $image . "...\n\n";

if(system($three_dt, "verify", $packed) != 0)
{
	my $code = $? >> 8;

	unlink($packed);
	die "Build failed: 3dt verify returned " . $code . "\n";
}

rename($packed, $image) or die "Build failed: cannot rename the packed image: $!\n";

print "\nImage complete!\n";

sub overlaps
{
	my ($start, $end, $ranges) = @_;

	return scalar grep { $start < $_->[1] && $_->[0] < $end } @{$ranges};
}

sub ordinary_file
{
	my ($entry) = @_;

	return $entry->{'kind'} eq "file" && ($entry->{'flags'} & 7) == 2 && $entry->{'block_size'} == 2048 && $entry->{'burst'} == 1 && $entry->{'gap'} == 0 && @{$entry->{'avatar_list'}} == 1 && $entry->{'avatar_list'}->[0] == $entry->{'start_block'};
}

sub read_file
{
	open(my $handle, '<:raw', $_[0]) or die "Build failed: cannot read " . $_[0] . ": $!\n";
	local $/;
	my $data = <$handle>;
	close($handle);

	return $data;
}

sub write_file
{
	my ($file, $data) = @_;

	open(my $handle, '>:raw', $file) or die "Build failed: cannot write " . $file . ": $!\n";
	print $handle $data;
	close($handle) or die "Build failed: cannot write " . $file . ": $!\n";
}
