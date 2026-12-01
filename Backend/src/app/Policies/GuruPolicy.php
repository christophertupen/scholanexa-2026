<?php

namespace App\Policies;

class GuruPolicy extends BasePolicy
{
    protected array $roles = ['admin', 'akademik'];
}
