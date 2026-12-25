use strict;
use warnings;
use Test::More;
use Variable::Declaration level => 1;

sub Int () { 'Local::Int' }
sub Local::Int::check { defined $_[1] && $_[1] =~ /^-?\d+\z/ }
sub Local::Int::get_message { "Invalid Int: $_[1]" }

sub ArrayRef ($) { bless $_[0], 'Local::ArrayRef' }
sub Local::ArrayRef::check {
    my ($self, $value) = @_;
    return ref($value) eq 'ARRAY' && !grep { !$self->[0]->check($_) } @$value;
}
sub Local::ArrayRef::get_message { 'Invalid ArrayRef' }

eval { let Int @items = (1, 'bad') };
like $@, qr/Invalid Int: bad/, 'check later array elements';

eval { let Int %items = (name => 1) };
is $@, '', 'ignore hash keys';
eval { let Int %items = (1 => 'bad') };
like $@, qr/Invalid Int: bad/, 'check hash values';

my $next = sub {
    static Int $value = 1;
    my $old = $value;
    $value = 'changed';
    return $old;
};
is $next->(), 1, 'initial static value';
is eval { $next->() }, 'changed', 'level one checks static only once';

is_deeply scalar eval q{
    let ($first,
         $second) = (1, 2);
    [$first, $second]
}, [1, 2], 'multiline declaration' or diag $@;

let (undef, @tail) = (1, 2, 3);
is_deeply \@tail, [2, 3], 'undef consumes a list item';

const (Int $left, undef, Int $right) = (1, 'skip', 2);
is $right, 2, 'skip a slot between typed constants';
eval { $right = 3 };
like $@, qr/read-only/, 'lock the constant after the discarded slot';

use Variable::Declaration level => 2;
is_deeply scalar eval q{
    let ArrayRef[Int] $items = [1];
    $items
}, [1], 'parameterized type' or diag $@;
eval q{ let ArrayRef[Int] $items = ['bad'] };
like $@, qr/Invalid ArrayRef/, 'check parameterized type';
eval q{ let ArrayRef[Int] $items = [1]; $items = ['bad'] };
like $@, qr/Invalid ArrayRef/, 'tie parameterized type';

done_testing;
