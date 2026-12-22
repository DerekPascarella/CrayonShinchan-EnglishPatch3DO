#!/usr/bin/perl

use strict;
use FindBin;
use lib "$FindBin::Bin/../lib";
use File::Path qw(make_path);
use SUBF qw(read_file_raw write_file_raw subf_read);
use CEL;

chdir("$FindBin::Bin/../..") or die "Graphics extraction failed: $!\n";

my $original = "disc_image_original_extracted/SINArt";
my $english = "disc_image_english_extracted/SINArt";
my $output = "custom_tools/graphics";
my %skip = map { $_ => 1 } ("Subtitles");
my ($written, $kept) = (0, 0);

die "Graphics extraction failed: " . $english . " is missing\n" if(!-d $english);

print "\nExtracting graphics...\n\n";

opendir(my $folder, $english) or die "Graphics extraction failed: cannot read " . $english . ": $!\n";
my @files = sort grep { -f $english . "/" . $_ } readdir($folder);
closedir($folder);

foreach my $file (@files)
{
	next if($skip{$file} || !-f $original . "/" . $file);

	my $before = read_file_raw($original . "/" . $file);
	my $after = read_file_raw($english . "/" . $file);

	next if($before eq $after);

	if($file =~ /^(.+)\.grf$/i)
	{
		container($1, $before, $after);
	}
	elsif($file =~ /^(.+)\.IMAG$/i)
	{
		save($output . "/IMAG/" . $1 . ".png", imag_image($after));
	}
	elsif(substr($after, 0, 4) eq "CCB ")
	{
		my $old = cel_frames(chunks_read($before));
		my $new = cel_frames(chunks_read($after));

		die "Graphics extraction failed: " . $file . " changed in a frame other than the first\n" if(grep { frame_key($old->[$_]) ne frame_key($new->[$_]) } (1 .. $#{$new}));

		save($output . "/CEL/" . $file . ".png", cel_image($after, 0));
	}
	else
	{
		die "Graphics extraction failed: " . $file . " differs, but it is not a graphic this kit knows\n";
	}
}

print "\nGraphics extraction complete! " . $written . " images written, " . $kept . " already there.\n";

sub container
{
	my ($name, $before, $after) = @_;

	my $old_members = subf_read($before);
	my $new_members = subf_read($after);

	for(my $index = 0; $index < scalar(@{$new_members}); $index ++)
	{
		my $new = $new_members->[$index];
		my $old = $old_members->[$index];

		next if($old && $old->{'Data'} eq $new->{'Data'});

		(my $label = $new->{'Name'}) =~ s/\.[^.]*$//;
		my $old_frames = $old ? cel_frames(chunks_read($old->{'Data'})) : [];
		my $new_frames = cel_frames(chunks_read($new->{'Data'}));

		for(my $frame = 0; $frame < scalar(@{$new_frames}); $frame ++)
		{
			next if($old && $old_frames->[$frame] && frame_key($old_frames->[$frame]) eq frame_key($new_frames->[$frame]));

			my $base = sprintf("%s/%s/%02d_%d_%s", $output, $name, $index, $frame, $label);

			save($base . ".png", cel_image($new->{'Data'}, $frame));

			next if(!$old || !$old_frames->[$frame]);

			my $old_info = cel_info($old_frames->[$frame]);
			my $new_info = cel_info($new_frames->[$frame]);

			next if(!$new_info->{'Coded'} || join(",", @{$old_info->{'PLUT'}}) eq join(",", @{$new_info->{'PLUT'}}));

			my @lines = map { sprintf("%d %02X%02X%02X\n", $_, map { ($_ << 3) | ($_ >> 2) } (($new_info->{'PLUT'}->[$_] >> 10) & 31, ($new_info->{'PLUT'}->[$_] >> 5) & 31, $new_info->{'PLUT'}->[$_] & 31)) } grep { $old_info->{'PLUT'}->[$_] != $new_info->{'PLUT'}->[$_] } (0 .. $#{$new_info->{'PLUT'}});

			save_text($base . ".plut", join("", @lines));
		}
	}
}

sub frame_key
{
	my $frame = $_[0];

	return join("\x00", map { $_ ? $_->{'Body'} : "" } @{$frame}{qw(CCB PLUT PDAT)});
}

sub save
{
	my ($file, $image) = @_;

	return if(kept($file));

	$image->write(file => $file, type => "png") or die "Graphics extraction failed: cannot write " . $file . ": " . $image->errstr . "\n";
	print "-> " . substr($file, length($output) + 1) . "\n";
	$written ++;
}

sub save_text
{
	my ($file, $text) = @_;

	return if(kept($file));

	write_file_raw($file, $text);
	print "-> " . substr($file, length($output) + 1) . "\n";
	$written ++;
}

sub kept
{
	my $file = $_[0];

	if(-e $file)
	{
		$kept ++;
		return 1;
	}

	(my $folder = $file) =~ s/\/[^\/]+$//;
	make_path($folder);

	return 0;
}
