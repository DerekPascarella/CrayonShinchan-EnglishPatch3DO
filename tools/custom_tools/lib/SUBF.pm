package SUBF;

use strict;
use Exporter 'import';

our @EXPORT_OK = qw(read_file_raw write_file_raw subf_read subf_build subf_member);

sub read_file_raw
{
	my $file = $_[0];

	open(my $handle, '<:raw', $file) or die "Cannot read " . $file . ": $!\n";
	local $/;
	my $data = <$handle>;
	close($handle);

	return $data // "";
}

sub write_file_raw
{
	my ($file, $data) = @_;

	open(my $handle, '>:raw', $file) or die "Cannot write " . $file . ": $!\n";
	print $handle $data;
	close($handle) or die "Cannot write " . $file . ": $!\n";
}

sub subf_read
{
	my $data = $_[0];

	my @members;

	for(my $position = 0; $position < length($data); )
	{
		die "subf_read() found " . (length($data) - $position) . " stray bytes at " . $position if($position + 0x30 > length($data));

		my ($id, $header, $size, $padded) = unpack("a4 N N N", substr($data, $position, 16));

		die "subf_read() found no SUBF header at " . $position if($id ne "SUBF" || $header != 0x30 || $padded < $size || $position + $header + $padded > length($data));

		my $name = substr($data, $position + 16, 16);

		$name =~ s/\x00.*//s;
		push(@members, { 'Name' => $name, 'NameField' => substr($data, $position + 16, 16), 'Extra' => substr($data, $position + 32, 16), 'Data' => substr($data, $position + $header, $size), 'Pad' => substr($data, $position + $header + $size, $padded - $size) });
		$position += $header + $padded;
	}

	return \@members;
}

sub subf_build
{
	my $members = $_[0];

	my $data = "";

	foreach my $member (@{$members})
	{
		my $size = length($member->{'Data'});
		my $padded = ($size + 15) & ~15;
		my $pad = length($member->{'Pad'} // "") == $padded - $size ? $member->{'Pad'} : "\x00" x ($padded - $size);

		$data .= pack("a4 N N N", "SUBF", 0x30, $size, $padded) . $member->{'NameField'} . $member->{'Extra'} . $member->{'Data'} . $pad;
	}

	return $data;
}

sub subf_member
{
	my ($members, $name) = @_;

	my @found = grep { $_->{'Name'} eq $name } @{$members};

	die "subf_member() found " . scalar(@found) . " members named " . $name if(scalar(@found) != 1);

	return $found[0];
}

1;
