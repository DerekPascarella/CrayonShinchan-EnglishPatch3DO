#!/usr/bin/perl

use strict;
use FindBin;
use lib "$FindBin::Bin/../lib";
use Encode qw(encode);
use File::Path qw(make_path);
use SUBF qw(read_file_raw write_file_raw subf_read);

chdir("$FindBin::Bin/../..") or die "Text extraction failed: $!\n";

my $original = "disc_image_original_extracted";
my $english = "disc_image_english_extracted";
my $font_file = "custom_tools/text/font/ark-pixel-12px-proportional-latin.bdf";
my $script_file = "custom_tools/text/subtitles.txt";
my $bgm_file = "custom_tools/text/bgm_subtitles.txt";
my $max_width = 256;
my $baseline = 219;
my $pitch = 14;
my $bgm_table = 0x52A24;
my $bgm_entry = 0x46;

die "Text extraction failed: " . $english . "/SINArt/Subtitles is missing\n" if(!-f $english . "/SINArt/Subtitles");

print "\nExtracting text...\n\n";

my $font = font_read($font_file);
my %code_of = map { glyph_key(glyph_cells($font->{$_})) => $_ } sort { $b <=> $a } grep { $font->{$_}->{'w'} && $font->{$_}->{'h'} } keys %{$font};
my $blob = subf_read(read_file_raw($english . "/SINArt/Subtitles"))->[0]->{'Data'};
my @header = unpack("l N34", $blob);
my ($offset_names, $offset_lines, $offset_glyphs, $name_count, $offset_bgm, $cheat_first) = @header[3, 4, 5, 9, 18, 31];
my @glyph_codes = glyph_codes();
my @lines = map { line_read(unpack("N", substr($blob, $offset_lines + 4 * $_, 4))) } (0 .. $cheat_first - 1);
my $banks = bank_index($original . "/SE");
my $lengths = $banks->{'Lengths'};
my (@blocks, %clips_of);

for(my $index = 0; $index < $name_count; $index ++)
{
	my ($name, $line) = unpack("Z12 N", substr($blob, $offset_names + 16 * $index, 16));
	(my $clip = $name) =~ s/\.aifc$//i;

	die "Text extraction failed: clip " . $clip . " is in no sound bank\n" if(!exists($banks->{'Bank'}->{$clip}));

	push(@blocks, { 'Clip' => $clip, 'Line' => $line & 0xFF });
	push(@{$clips_of{$line & 0xFF}}, $#blocks);
}

foreach my $line (keys %clips_of)
{
	my @members = @{$clips_of{$line}};
	my $wanted = $lines[$line]->{'Frames'};
	my ($most) = sort { $b <=> $a } map { hold_frames($lines[$line]->{'Text'}, $lengths->{$blocks[$_]->{'Clip'}}) } @members;

	$blocks[$members[0]]->{'Hold'} = seconds($wanted) if($most != $wanted);
}

my $script = "";

foreach my $block (@blocks)
{
	$script .= "\@BLOCK clip=" . $block->{'Clip'} . " bank=" . join(",", @{$banks->{'Bank'}->{$block->{'Clip'}}}) . (defined($block->{'Hold'}) ? " hold=" . $block->{'Hold'} : "") . "\r\n";
	$script .= "EN\t" . $lines[$block->{'Line'}]->{'Text'} . "\r\n\@END\r\n\r\n";
}

save($script_file, $script, scalar(@blocks) . " clips");

my $executable = read_file_raw($original . "/launchme");
my (@tracks, %seen);

for(my $index = 0; $index < 128; $index ++)
{
	my ($name) = unpack("Z32", substr($executable, $bgm_table + $index * $bgm_entry, 32));

	last if($name !~ m{^BGM/(.+)$});

	my $offset = unpack("N", substr($blob, $offset_bgm + 4 * ($index + 1), 4));

	push(@tracks, { 'Name' => $1, 'Offset' => $offset }) if($offset && !$seen{$offset} ++);
}

my ($bgm, $cues) = ("", 0);

foreach my $track (sort { $a->{'Offset'} <=> $b->{'Offset'} } @tracks)
{
	$bgm .= "\@TRACK " . $track->{'Name'} . "\r\n";

	for(my $position = $track->{'Offset'}; ; $position += 12)
	{
		my ($start, $duration, $line) = unpack("N3", substr($blob, $position, 12));

		last if($start == 0xFFFFFFFF);

		my $from = seconds($start);
		my $to = end_seconds($from, $duration);

		$bgm .= "\@CUE " . $from . " " . $to . "\r\nEN\t" . $lines[$line]->{'Text'} . "\r\n\@END\r\n";
		$cues ++;
	}
}

save($bgm_file, $bgm, scalar(@tracks) . " BGM tracks, " . $cues . " cues");

print "\nText extraction complete!\n";

sub line_read
{
	my $offset = $_[0];

	my ($frames, $count) = unpack("N2", substr($blob, $offset, 8));
	my @placed = map { [$_ & 0x1FF, ($_ >> 9) & 0xFF, $_ >> 17] } unpack("N" . $count, substr($blob, $offset + 24, 4 * $count));
	my %rows;

	foreach my $glyph (@placed)
	{
		my $code = $glyph_codes[$glyph->[2]];
		my $source = $font->{$code};

		push(@{$rows{$glyph->[1] + $source->{'y'} + $source->{'h'} + 1}}, [$glyph->[0] - $source->{'x'} + 1, $code]);
	}

	my @texts;

	foreach my $y (sort { $a <=> $b } keys %rows)
	{
		my @row = sort { $a->[0] <=> $b->[0] } @{$rows{$y}};
		my $text = "";

		for(my $i = 0; $i < scalar(@row); $i ++)
		{
			$text .= chr($row[$i]->[1]);

			next if($i == $#row);

			my $gap = $row[$i + 1]->[0] - $row[$i]->[0] - $font->{$row[$i]->[1]}->{'dw'};

			die "Text extraction failed: a gap of " . $gap . " pixels in a subtitle row is not a run of spaces\n" if($gap < 0 || $gap % $font->{32}->{'dw'});

			$text .= " " x ($gap / $font->{32}->{'dw'});
		}

		push(@texts, $text);
	}

	my $text = scalar(@texts) == 2 && join("|", wrap(join(" ", @texts))) eq join("|", @texts) ? join(" ", @texts) : join("\\n", @texts);

	die "Text extraction failed: \"" . $text . "\" does not lay out the way it does on the disc\n" if(layout_key($text) ne placed_key(map { join(",", @{$_}[0, 1], $glyph_codes[$_->[2]]) } @placed));

	return { 'Text' => $text, 'Frames' => $frames };
}

sub glyph_codes
{
	my $first = unpack("N", substr($blob, $offset_glyphs, 4));
	my @codes;

	for(my $position = $offset_glyphs; $position < $first; $position += 16)
	{
		my ($data, $pre0, $pre1) = unpack("N3", substr($blob, $position, 12));
		my ($width, $height, $words) = (($pre1 & 0x7FF) + 1, (($pre0 >> 6) & 0x3FF) + 1, ($pre1 >> 24) + 2);
		my $key = join(",", $width, $height, unpack("H*", substr($blob, $data, $height * $words * 4)));

		die "Text extraction failed: glyph " . scalar(@codes) . " matches no character of the font\n" if(!exists($code_of{$key}));

		push(@codes, $code_of{$key});
	}

	return @codes;
}

sub glyph_cells
{
	my $source = $_[0];

	my ($width, $height) = ($source->{'w'} + 2, $source->{'h'} + 2);
	my @cells = map { [(0) x $width] } (1 .. $height);

	for(my $y = 0; $y < $source->{'h'}; $y ++)
	{
		for(my $x = 0; $x < $source->{'w'}; $x ++)
		{
			next if(substr($source->{'rows'}->[$y], $x, 1) ne "1");

			for(my $dy = 0; $dy <= 2; $dy ++)
			{
				for(my $dx = 0; $dx <= 2; $dx ++)
				{
					$cells[$y + $dy]->[$x + $dx] ||= 1;
				}
			}
		}
	}

	for(my $y = 0; $y < $source->{'h'}; $y ++)
	{
		for(my $x = 0; $x < $source->{'w'}; $x ++)
		{
			$cells[$y + 1]->[$x + 1] = 2 if(substr($source->{'rows'}->[$y], $x, 1) eq "1");
		}
	}

	return \@cells;
}

sub glyph_key
{
	my $cells = $_[0];

	my ($width, $height) = (scalar(@{$cells->[0]}), scalar(@{$cells}));
	my $words = int(($width * 2 + 31) / 32);

	$words = 2 if($words < 2);

	return join(",", $width, $height, unpack("H*", join("", map { pack("B*", join("", map { sprintf("%02b", $_) } @{$_}) . ("0" x ($words * 32 - 2 * $width))) } @{$cells})));
}

sub layout_key
{
	my $text = $_[0];

	my @rows = map { wrap($_) } split(/\\n/, $text);
	my $y = $baseline - $pitch * (scalar(@rows) - 1);
	my @placed;

	foreach my $row (@rows)
	{
		my $x = int((320 - row_width($row)) / 2);

		foreach my $code (map { ord } split(//, $row))
		{
			my $source = $font->{$code};

			push(@placed, join(",", $x + $source->{'x'} - 1, $y - $source->{'y'} - $source->{'h'} - 1, $code)) if($source->{'w'} && $source->{'h'});
			$x += $source->{'dw'};
		}

		$y += $pitch;
	}

	return placed_key(@placed);
}

sub placed_key
{
	my @placed = map { [split(/,/, $_)] } @_;
	my ($left, $top) = @{$placed[0]}[0, 1];

	return join("|", map { join(",", $_->[0] - $left, $_->[1] - $top, $_->[2]) } @placed);
}

sub wrap
{
	my $row = $_[0];

	return ($row) if(row_width($row) <= $max_width);

	my @words = split(/ /, $row);
	my ($best, $score);

	for(my $i = 1; $i < scalar(@words); $i ++)
	{
		my ($first, $second) = (join(" ", @words[0 .. $i - 1]), join(" ", @words[$i .. $#words]));
		my ($a, $b) = (row_width($first), row_width($second));

		next if($a > $max_width || $b > $max_width);

		($best, $score) = ([$first, $second], abs($a - $b)) if(!defined($score) || abs($a - $b) < $score);
	}

	return $best ? @{$best} : ($row);
}

sub row_width
{
	my $width = 0;

	$width += $font->{$_}->{'dw'} foreach (map { ord } split(//, $_[0]));

	return $width - 1;
}

sub hold_frames
{
	my ($text, $seconds) = @_;

	my $letters = () = $text =~ /\S/g;
	my $frames = int($seconds * 60 + 0.5) + 24;
	my $reading = int($letters * 60 / 15 + 0.5);

	$frames = $reading if($reading > $frames);
	$frames = 72 if($frames < 72);

	return $frames;
}

sub seconds
{
	my $frames = $_[0];

	foreach my $places (2 .. 6)
	{
		my $text = sprintf("%." . $places . "f", $frames / 60);

		return $text if(int($text * 60 + 0.5) == $frames);
	}

	die "Text extraction failed: no time in seconds gives " . $frames . " frames\n";
}

sub end_seconds
{
	my ($start, $frames) = @_;

	foreach my $places (2 .. 6)
	{
		my $text = sprintf("%." . $places . "f", $start + $frames / 60);

		return $text if(int(($text - $start) * 60 + 0.5) == $frames);
	}

	die "Text extraction failed: no end time gives " . $frames . " frames after " . $start . "\n";
}

sub bank_index
{
	my $folder = $_[0];

	my (%bank, %lengths);

	foreach my $file (sort glob($folder . "/*.AIFC"))
	{
		(my $name = $file) =~ s/.*\///;
		$name =~ s/\.AIFC$//i;

		foreach my $member (@{subf_read(read_file_raw($file))})
		{
			(my $clip = $member->{'Name'}) =~ s/\.aifc$//i;
			my $data = $member->{'Data'};
			my $comm = index($data, "COMM");

			next if($comm < 0);

			my ($frames, $exponent, $mantissa) = unpack("x10 N x2 n N", substr($data, $comm, 26));
			my $rate = $mantissa * 2 ** (($exponent & 0x7FFF) - 16383 - 31);

			push(@{$bank{$clip}}, $name) if(!grep { $_ eq $name } @{$bank{$clip} // []});
			$lengths{$clip} = $frames / $rate if($rate);
		}
	}

	return { 'Bank' => \%bank, 'Lengths' => \%lengths };
}

sub font_read
{
	my $file = $_[0];

	open(my $handle, '<', $file) or die "Text extraction failed: cannot read " . $file . ": $!\n";

	my (%glyphs, $glyph, $bitmap);

	while(my $line = <$handle>)
	{
		$line =~ s/\r?\n$//;

		if($line =~ /^ENCODING (-?\d+)/)
		{
			$glyph = { 'code' => $1, 'rows' => [] };
		}
		elsif($line =~ /^DWIDTH (-?\d+)/)
		{
			$glyph->{'dw'} = $1;
		}
		elsif($line =~ /^BBX (-?\d+) (-?\d+) (-?\d+) (-?\d+)/)
		{
			@{$glyph}{qw(w h x y)} = ($1, $2, $3, $4);
		}
		elsif($line =~ /^BITMAP/)
		{
			$bitmap = 1;
		}
		elsif($line =~ /^ENDCHAR/)
		{
			$bitmap = 0;
			$glyphs{$glyph->{'code'}} = $glyph if($glyph->{'code'} >= 32);
		}
		elsif($bitmap)
		{
			push(@{$glyph->{'rows'}}, substr(unpack("B*", pack("H*", $line)), 0, $glyph->{'w'}));
		}
	}

	close($handle);

	return \%glyphs;
}

sub save
{
	my ($file, $text, $summary) = @_;

	if(-e $file)
	{
		print "-> " . $file . " is already there, kept\n";
		return;
	}

	write_file_raw($file, encode("UTF-8", $text));
	print "-> " . $file . ", " . $summary . "\n";
}
