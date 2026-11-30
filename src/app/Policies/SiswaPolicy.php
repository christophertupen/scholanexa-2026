<?php

namespace App\Policies;

class SiswaPolicy extends BasePolicy
{
    protected array $roles = ['admin', 'akademik'];
}
