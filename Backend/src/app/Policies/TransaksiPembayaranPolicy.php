<?php

namespace App\Policies;

class TransaksiPembayaranPolicy extends BasePolicy
{
    protected array $roles = ['admin', 'akademik'];
}
