-- WXK10-010 ドント・コール
-- アンコール －《コインアイコン》《コインアイコン》（アンコールコストを追加で支払って使用してもよい。そうした場合、これは追加で「このカードをルリグデッキに戻す。」を得る）
-- 以下の２つから１つを選ぶ。
-- ①このターン、対戦相手は自分の効果によって、カードを引いたりカードを手札に加えることができない。
-- ②対戦相手のシグニ１体を対象とし、《青》を支払ってもよい。そうした場合、それをダウンする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetEncore(2)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetOperation(function(e,tp,eg)
    if e:GetLabel()==0 then
      -- [の間] 「このターン、対戦相手は自分の効果によって、カードを引いたりカードを手札に加えることができない」
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_FIELD)
      e1:SetCode(EFFECT_NO_MOVE)
      e1:SetTargetRange(0,aux.LOCATION_NONFIELD-LOCATION_HAND+LOCATION_SZONE)
      e1:SetValue(function(ef,x,to_loc,reason,rp) return reason&REASON_EFFECT~=0 and rp==1-tp and to_loc&LOCATION_HAND~=0 end)
      e1:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(e1,tp)
    else
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if not tc then return end
      if Duel.CanPayEna(tp,"{U}") and Duel.SelectYesNo(tp) then
        Duel.SendToTrash(Duel.SelectEnaCost(tp,"{U}"),REASON_COST)
        Duel.Down(tc)
      end
    end
  end)
  c:RegisterEffect(e1)
end
