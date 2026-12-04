-- WXDi-P07-059 サーブ・カラー (スペル)
-- ベット―《コインアイコン》
-- カードを１枚引く。その後、色１つを宣言する。あなたのシグニ１体を対象とし、次の対戦相手のターン終了時まで、それは①を得る。あなたがベットしていた場合、代わりに②を得る。
-- ①「【常】：対戦相手のターンの間、これは【シャドウ（宣言された色のシグニ）】を得る。」
-- ②「【常】：対戦相手のターンの間、これは【シャドウ（宣言された色）】を得る。」
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetBet(1)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    local cols={COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}
    local col=cols[Duel.SelectOption(tp,aux.Stringid(id,2),aux.Stringid(id,3),aux.Stringid(id,4),aux.Stringid(id,5),aux.Stringid(id,6))+1]
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil):GetFirst()
    if not tc then return end
    local bet=Duel.IsBet()
    -- [まで] 次の対戦相手のターン終了時まで 얻는 【常】(그 안은 [の間] 상대 턴 동안)
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE)
    g:SetDescription(aux.Stringid(id,bet and 1 or 0))
    g:SetCode(EFFECT_SHADOW)
    g:SetRange(LOCATION_SZONE)
    g:SetCondition(function(e2) return Duel.GetTurnPlayer()~=e2:GetHandlerPlayer() end)
    g:SetValue(function(e2,x) return x and x:IsColor(col) and (bet or x:IsType(TYPE_SIGNI)) end)
    g:SetReset(RESET_PHASE+PHASE_END,2)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
end
