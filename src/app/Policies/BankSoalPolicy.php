<?php

namespace App\Policies;

class BankSoalPolicy extends BasePolicy
{
    protected array $roles = ['admin', 'akademik', 'guru'];
}
